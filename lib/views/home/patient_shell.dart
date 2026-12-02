// lib/views/home/patient_shell.dart
//
// Hasta kabuğu: alt gezinme çubuğu ve üç sekme.
//
//  - Bugün: TodayScreen (günün dozları, "aldım / atla"). Çıkış düğmesi bu
//    sekmenin çubuğundadır.
//  - İlaçlarım: MedicationListScreen (ilaçlar ve doz planı ekleme).
//  - İstatistik: StatsScreen (son 7 günün uyumu).
//
// Sekmeler IndexedStack içinde tutulur; sekme değiştirince her sekmenin
// durumu (liste, kaydırma konumu) korunur ve akışlar yeniden açılmaz. Her
// sekme kendi Scaffold ve AppBar'ına sahiptir.
//
// [notificationService] verilirse kabuk açıkken bir ReminderScheduler
// çalışır: bildirim izni istenir, hatırlatmalar plan ve kayıtlara göre güncel
// tutulur. Çıkış yapılırken zamanlayıcı durdurulur ve planlanmış tüm
// bildirimler silinir (başka kullanıcıya ait hatırlatma kalmasın).
//
// [careLinkRepository] ve [patientName] verilirse Bugün çubuğunda "Bakıcı
// davet et" düğmesi görünür ve InviteCaregiverScreen'i açar.
//
// [scannerBuilder], [now] ve [refreshInterval] testlerde kamera ve saat
// yerine sahte değer takmak içindir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../repositories/care_link_repository.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/drug_catalog_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../services/notification_service.dart';
import '../../services/reminder_scheduler.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../care/invite_caregiver_screen.dart';
import '../medications/medication_list_screen.dart';
import '../scan/scan_screen.dart';
import '../stats/stats_screen.dart';
import '../today/today_screen.dart';

/// Rolü hasta olan kullanıcının ana kabuğu.
class PatientShell extends StatefulWidget {
  const PatientShell({
    super.key,
    required this.medicationRepository,
    required this.scheduleRepository,
    required this.doseLogRepository,
    required this.uid,
    this.careLinkRepository,
    this.drugCatalog,
    this.patientName,
    this.notificationService,
    this.scannerBuilder,
    this.now,
    this.refreshInterval,
  });

  /// İlaçların okunduğu ve yazıldığı repository.
  final MedicationRepository medicationRepository;

  /// Doz planlarının okunduğu ve yazıldığı repository.
  final ScheduleRepository scheduleRepository;

  /// Doz kayıtlarının okunduğu ve yazıldığı repository.
  final DoseLogRepository doseLogRepository;

  /// Kullanıcının kimliği.
  final String uid;

  /// Bakıcı davetlerinin yazıldığı repository; null ise davet düğmesi yok.
  final CareLinkRepository? careLinkRepository;

  /// Karekoddan ilaç adı bulan katalog; null ise ad aranmaz.
  final DrugCatalogRepository? drugCatalog;

  /// Bakıcının listesinde görünecek hasta adı; null ise davet düğmesi yok.
  final String? patientName;

  /// Doz hatırlatma bildirimleri; null ise bildirim planlanmaz.
  final NotificationService? notificationService;

  /// Tarama ekranındaki kamera görüntüsü; verilmezse gerçek kamera kullanılır.
  final ScannerBuilder? scannerBuilder;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// Bugün, İstatistik sekmelerinin ve bildirim zamanlayıcının zamanı
  /// yenileme aralığı; null ise yenilenmez.
  final Duration? refreshInterval;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  /// Seçili sekme; "Bugün" ile başlar.
  int _index = 0;

  ReminderScheduler? _scheduler;

  /// Çıkıştan sonra zamanlayıcı yeniden başlatılmasın.
  bool _remindersActive = true;

  late AppLocalizations _l10n;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _l10n = AppLocalizations.of(context);
    _startReminders();
  }

  @override
  void dispose() {
    _scheduler?.dispose();
    super.dispose();
  }

  /// Bildirim servisi varsa zamanlayıcıyı bir kez başlatır.
  void _startReminders() {
    final service = widget.notificationService;
    if (service == null || _scheduler != null || !_remindersActive) return;

    _scheduler = ReminderScheduler(
      scheduleRepository: widget.scheduleRepository,
      medicationRepository: widget.medicationRepository,
      doseLogRepository: widget.doseLogRepository,
      notificationService: service,
      uid: widget.uid,
      texts: _texts,
      now: widget.now,
      refreshInterval: widget.refreshInterval,
    )..start();
  }

  /// Güncel dile göre bildirim metinleri.
  ReminderTexts _texts() => ReminderTexts(
        channelName: _l10n.notificationChannelName,
        channelDescription: _l10n.notificationChannelDescription,
        title: _l10n.notificationTitle,
        bodyFor: _l10n.notificationBody,
      );

  /// Bakıcı davet ekranını açar; davet için gerekenler yoksa null döner.
  VoidCallback? get _inviteCaregiver {
    final repository = widget.careLinkRepository;
    final patientName = widget.patientName;
    if (repository == null || patientName == null) return null;

    return () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => InviteCaregiverScreen(
              repository: repository,
              patientUid: widget.uid,
              patientName: patientName,
              now: widget.now,
            ),
          ),
        );
  }

  /// Zamanlayıcıyı durdurur, planlanmış bildirimleri siler ve çıkış yapar.
  Future<void> _signOut() async {
    final authViewModel = context.read<AuthViewModel>();

    _remindersActive = false;
    _scheduler?.dispose();
    _scheduler = null;
    try {
      await widget.notificationService?.cancelAll();
    } catch (_) {
      // Bildirimler silinemese de çıkış yapılır.
    }
    await authViewModel.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TodayScreen(
            scheduleRepository: widget.scheduleRepository,
            doseLogRepository: widget.doseLogRepository,
            medicationRepository: widget.medicationRepository,
            uid: widget.uid,
            now: widget.now,
            refreshInterval: widget.refreshInterval,
            onSignOut: _signOut,
            onInviteCaregiver: _inviteCaregiver,
          ),
          MedicationListScreen(
            repository: widget.medicationRepository,
            scheduleRepository: widget.scheduleRepository,
            uid: widget.uid,
            drugCatalog: widget.drugCatalog,
            scannerBuilder: widget.scannerBuilder,
            now: widget.now,
          ),
          StatsScreen(
            scheduleRepository: widget.scheduleRepository,
            doseLogRepository: widget.doseLogRepository,
            uid: widget.uid,
            now: widget.now,
            refreshInterval: widget.refreshInterval,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today),
            label: l10n.today,
          ),
          NavigationDestination(
            icon: const Icon(Icons.medication_outlined),
            selectedIcon: const Icon(Icons.medication),
            label: l10n.medicationsTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: l10n.statistics,
          ),
        ],
      ),
    );
  }
}