// lib/views/medications/medication_list_screen.dart
//
// "İlaçlarım" ekranı.
//
// Kullanıcının ilaçlarını son kullanma tarihine göre listeler. Durumu ekranın
// kendi MedicationListViewModel'i yönetir (yükleniyor, boş, liste, hata).
// Her ilaçta SKT gösterilir; SKT geçmişse ya da 30 gün veya daha az
// kalmışsa durum ikon, renk ve yazıyla belirtilir.
//
// Ekleme girişleri: "Karekodla ekle" (ScanScreen -> MedicationFormScreen) ve
// çubuktaki "Elle ekle". Her ilaç kartında "Doz planı ekle" düğmesi
// ScheduleFormScreen'i açar. Silme, onay penceresinden sonra yapılır.
// Gezinme bu ekranın işidir (Navigator.push); kayıt başarılı olunca tarama
// ekranı da kapanır.
//
// [scannerBuilder] ve [now] testlerde kamera ve saat yerine sahte değer
// takmak içindir.

import 'package:flutter/material.dart';

import '../../core/utils/gs1_parser.dart';
import '../../l10n/app_localizations.dart';
import '../../models/medication.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../viewmodels/medication_list_viewmodel.dart';
import '../scan/scan_screen.dart';
import '../schedule/schedule_form_screen.dart';
import 'medication_form_screen.dart';

/// SKT'ye bu kadar gün ya da daha az kalan ilaç "yaklaşıyor" sayılır.
const int _expiringSoonDays = 30;

/// Bir ilacın son kullanma tarihine göre durumu.
enum _ExpiryStatus { valid, expiringSoon, expired }

/// SKT durumunu hesaplar. SKT günü dahil ilaç hâlâ geçerlidir.
_ExpiryStatus _expiryStatusOf(DateTime expiryDate, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  if (expiryDate.isBefore(today)) return _ExpiryStatus.expired;
  if (expiryDate.difference(today).inDays <= _expiringSoonDays) {
    return _ExpiryStatus.expiringSoon;
  }
  return _ExpiryStatus.valid;
}

/// Kullanıcının ilaç listesini gösteren ve ilaç ekleme girişlerini sunan ekran.
class MedicationListScreen extends StatefulWidget {
  const MedicationListScreen({
    super.key,
    required this.repository,
    required this.scheduleRepository,
    required this.uid,
    this.scannerBuilder,
    this.now,
  });

  /// İlaçların okunduğu ve yazıldığı repository.
  final MedicationRepository repository;

  /// Doz planlarının yazıldığı (ve ilaç silinince silindiği) repository.
  final ScheduleRepository scheduleRepository;

  /// İlaçların sahibi olan kullanıcının kimliği.
  final String uid;

  /// Tarama ekranındaki kamera görüntüsü; verilmezse gerçek kamera kullanılır.
  final ScannerBuilder? scannerBuilder;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  @override
  State<MedicationListScreen> createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends State<MedicationListScreen> {
  late final MedicationListViewModel _viewModel;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _viewModel = MedicationListViewModel(
      repository: widget.repository,
      scheduleRepository: widget.scheduleRepository,
      uid: widget.uid,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Karekod tarama akışını başlatır. Kayıt başarılı olunca tarama ekranı da
  /// kapanır ve liste ekranına dönülür.
  void _addByScan() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (scanContext) {
          Future<void> onScanned(Gs1Data data) async {
            final saved = await Navigator.of(scanContext).push<bool>(
              MaterialPageRoute(
                builder: (_) => MedicationFormScreen(
                  repository: widget.repository,
                  uid: widget.uid,
                  scanData: data,
                  now: widget.now,
                ),
              ),
            );
            if (saved == true && scanContext.mounted) {
              Navigator.of(scanContext).pop();
            }
          }

          final scannerBuilder = widget.scannerBuilder;
          return scannerBuilder == null
              ? ScanScreen(onScanned: onScanned)
              : ScanScreen(onScanned: onScanned, scannerBuilder: scannerBuilder);
        },
      ),
    );
  }

  /// Boş bir elle ekleme formu açar.
  void _addManually() {
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MedicationFormScreen(
          repository: widget.repository,
          uid: widget.uid,
          now: widget.now,
        ),
      ),
    );
  }

  /// [medication] için doz planı formunu açar.
  void _addSchedule(Medication medication) {
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleFormScreen(
          repository: widget.scheduleRepository,
          uid: widget.uid,
          medicationId: medication.id,
          medicationName: medication.name,
          now: widget.now,
        ),
      ),
    );
  }

  /// Onay alıp ilacı siler; başarısız olursa uyarı gösterir.
  Future<void> _confirmDelete(Medication medication) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteMedicationTitle),
        content: Text(l10n.deleteMedicationMessage(medication.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteMedication),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _viewModel.delete(medication.id);
    if (!mounted) return;

    if (_viewModel.deleteFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.medicationDeleteFailed)),
      );
      _viewModel.clearDeleteFailure();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.medicationsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addManually,
            icon: const Icon(Icons.edit_note),
            onPressed: _addManually,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addByScan,
        icon: const Icon(Icons.qr_code_scanner),
        label: Text(l10n.addByScan),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            switch (_viewModel.status) {
              case MedicationListStatus.loading:
                return Center(
                  child: CircularProgressIndicator(semanticsLabel: l10n.loading),
                );
              case MedicationListStatus.error:
                return _MessageView(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.medicationsLoadFailed,
                  action: FilledButton(
                    onPressed: _viewModel.retry,
                    child: Text(l10n.retry),
                  ),
                );
              case MedicationListStatus.ready:
                final medications = _viewModel.medications;
                if (medications.isEmpty) {
                  return _MessageView(
                    icon: Icons.medication_outlined,
                    message: l10n.medicationsEmpty,
                    hint: l10n.medicationsEmptyHint,
                  );
                }
                final now = _now();
                return ListView.builder(
                  // Alttaki kayan düğmenin son kartı kapatmaması için boşluk.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: medications.length,
                  itemBuilder: (context, index) {
                    final medication = medications[index];
                    return _MedicationTile(
                      medication: medication,
                      status: _expiryStatusOf(medication.expiryDate, now),
                      onAddSchedule: () => _addSchedule(medication),
                      onDelete: () => _confirmDelete(medication),
                    );
                  },
                );
            }
          },
        ),
      ),
    );
  }
}

/// Tek bir ilacı gösteren kart.
class _MedicationTile extends StatelessWidget {
  const _MedicationTile({
    required this.medication,
    required this.status,
    required this.onAddSchedule,
    required this.onDelete,
  });

  final Medication medication;
  final _ExpiryStatus status;
  final VoidCallback onAddSchedule;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(medication.expiryDate);
    final ingredient = medication.activeIngredient;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        title: Text(medication.name, style: theme.textTheme.titleMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ingredient != null) Text(ingredient),
            Text(l10n.expiryLabel(date)),
            if (status != _ExpiryStatus.valid)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _ExpiryBadge(status: status),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.addSchedule,
              icon: const Icon(Icons.alarm_add_outlined),
              onPressed: onAddSchedule,
            ),
            IconButton(
              tooltip: l10n.deleteMedication,
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

/// SKT durumunu ikon, renk ve yazıyla gösteren etiket.
class _ExpiryBadge extends StatelessWidget {
  const _ExpiryBadge({required this.status});

  final _ExpiryStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isExpired = status == _ExpiryStatus.expired;
    final color =
        isExpired ? theme.colorScheme.error : theme.colorScheme.tertiary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isExpired ? Icons.error_outline : Icons.warning_amber_outlined,
          size: 18,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          isExpired ? l10n.expiryExpired : l10n.expiryExpiringSoon,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Ortalanmış ikon, mesaj ve isteğe bağlı ipucu ya da eylem (boş ve hata
/// durumları için).
class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    this.hint,
    this.action,
  });

  final IconData icon;
  final String message;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (hint != null) ...[
              const SizedBox(height: 8),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}