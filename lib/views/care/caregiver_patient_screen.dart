// lib/views/care/caregiver_patient_screen.dart
//
// Bakıcının bir hastayı izlediği ekran: alt gezinmeyle iki sekme.
//
//  - Bugün: hastanın günün dozları (TodayScreen, salt okunur: "aldım / atla"
//    düğmeleri yok). Kaçırılan dozlar kırmızı ikon ve yazıyla görünür;
//    hasta bir dozu işaretleyince liste canlı güncellenir.
//  - İstatistik: hastanın son 7 günlük uyumu (StatsScreen).
//
// Veriler hastanın kimliğiyle (link.patientUid) okunur; Firestore kuralları
// bağlı bakıcıya bu belgeler için yalnızca okuma izni verir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/care_link.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../stats/stats_screen.dart';
import '../today/today_screen.dart';

/// Bir hastanın dozlarını ve istatistiğini salt okunur gösteren ekran.
class CaregiverPatientScreen extends StatefulWidget {
  const CaregiverPatientScreen({
    super.key,
    required this.link,
    required this.medicationRepository,
    required this.scheduleRepository,
    required this.doseLogRepository,
    this.now,
    this.refreshInterval,
  });

  /// İzlenen hastayla olan bağlantı.
  final CareLink link;

  /// Hastanın ilaçlarının okunduğu repository.
  final MedicationRepository medicationRepository;

  /// Hastanın doz planlarının okunduğu repository.
  final ScheduleRepository scheduleRepository;

  /// Hastanın doz kayıtlarının okunduğu repository.
  final DoseLogRepository doseLogRepository;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// Zamanı yenileme aralığı; null ise yenilenmez.
  final Duration? refreshInterval;

  @override
  State<CaregiverPatientScreen> createState() =>
      _CaregiverPatientScreenState();
}

class _CaregiverPatientScreenState extends State<CaregiverPatientScreen> {
  /// Seçili sekme; "Bugün" ile başlar.
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final patientUid = widget.link.patientUid;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TodayScreen(
            scheduleRepository: widget.scheduleRepository,
            doseLogRepository: widget.doseLogRepository,
            medicationRepository: widget.medicationRepository,
            uid: patientUid,
            title: widget.link.patientName,
            readOnly: true,
            now: widget.now,
            refreshInterval: widget.refreshInterval,
          ),
          StatsScreen(
            scheduleRepository: widget.scheduleRepository,
            doseLogRepository: widget.doseLogRepository,
            uid: patientUid,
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
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: l10n.statistics,
          ),
        ],
      ),
    );
  }
}
