// lib/views/today/today_screen.dart
//
// "Bugün" ekranı.
//
// Günün dozlarını doz saatine göre listeler; her doz için ilaç adı, saat,
// not ve durum (bekliyor, alındı, atlandı, kaçırıldı) gösterilir. Bekleyen
// ve kaçırılmış dozlarda "Aldım" ve "Atla" düğmeleri bulunur. Üstte günün
// tarihi ve "alınan / toplam" ilerleme özeti yer alır.
//
// Durumu ekranın kendi TodayViewModel'i yönetir. Durum renkle birlikte ikon
// ve yazıyla gösterilir. [refreshInterval] verilirse ViewModel zamanı düzenli
// yeniler (bekleyen doz kaçırıldıya döner, gece yarısı gün değişir);
// testlerde verilmez. [onSignOut] verilirse çubukta çıkış düğmesi görünür.
// [onInviteCaregiver] verilirse çubukta "Bakıcı davet et" düğmesi görünür.
//
// Bakıcı, hastasının dozlarını [readOnly] ile izler: "aldım / atla"
// düğmeleri gizlenir, başlık olarak [title] (hasta adı) gösterilir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/enums/dose_status.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../viewmodels/today_viewmodel.dart';

/// Günün dozlarını gösteren ve "aldım / atla" kaydını alan ekran.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.scheduleRepository,
    required this.doseLogRepository,
    required this.medicationRepository,
    required this.uid,
    this.onSignOut,
    this.onInviteCaregiver,
    this.title,
    this.readOnly = false,
    this.now,
    this.refreshInterval,
  });

  /// Doz planlarının okunduğu repository.
  final ScheduleRepository scheduleRepository;

  /// Doz kayıtlarının okunduğu ve yazıldığı repository.
  final DoseLogRepository doseLogRepository;

  /// İlaç adlarının okunduğu repository.
  final MedicationRepository medicationRepository;

  /// Kullanıcının kimliği.
  final String uid;

  /// Doluysa çubukta çıkış düğmesi gösterilir ve dokunulunca çağrılır.
  final VoidCallback? onSignOut;

  /// Doluysa çubukta "Bakıcı davet et" düğmesi gösterilir.
  final VoidCallback? onInviteCaregiver;

  /// Çubuk başlığı; null ise "Bugün" yazılır.
  final String? title;

  /// Doğruysa dozlar yalnızca gösterilir, işaretlenemez (bakıcı görünümü).
  final bool readOnly;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// ViewModel'in zamanı yenileme aralığı; null ise yenilenmez.
  final Duration? refreshInterval;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final TodayViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = TodayViewModel(
      scheduleRepository: widget.scheduleRepository,
      doseLogRepository: widget.doseLogRepository,
      medicationRepository: widget.medicationRepository,
      uid: widget.uid,
      now: widget.now,
      refreshInterval: widget.refreshInterval,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Aldım / atla işlemini çalıştırır; kayıt başarısızsa uyarı gösterir.
  Future<void> _act(Future<void> Function() action) async {
    await action();
    if (!mounted) return;

    if (_viewModel.actionFailed) {
      final message = AppLocalizations.of(context).doseActionFailed;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      _viewModel.clearActionFailure();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? l10n.today),
        actions: [
          if (widget.onInviteCaregiver != null)
            IconButton(
              tooltip: l10n.inviteCaregiver,
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: widget.onInviteCaregiver,
            ),
          if (widget.onSignOut != null)
            IconButton(
              tooltip: l10n.signOut,
              icon: const Icon(Icons.logout),
              onPressed: widget.onSignOut,
            ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            switch (_viewModel.status) {
              case TodayStatus.loading:
                return Center(
                  child: CircularProgressIndicator(semanticsLabel: l10n.loading),
                );
              case TodayStatus.error:
                return _MessageView(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.todayLoadFailed,
                  action: FilledButton(
                    onPressed: _viewModel.retry,
                    child: Text(l10n.retry),
                  ),
                );
              case TodayStatus.ready:
                if (_viewModel.doses.isEmpty) {
                  return _MessageView(
                    icon: Icons.event_available_outlined,
                    message: l10n.todayEmpty,
                    hint: l10n.todayEmptyHint,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _ProgressHeader(
                      day: _viewModel.day,
                      taken: _viewModel.takenCount,
                      total: _viewModel.totalCount,
                    ),
                    const SizedBox(height: 16),
                    for (final dose in _viewModel.doses)
                      _DoseCard(
                        time: _formatTime(context, dose.slot.scheduledAt),
                        medicationName: dose.medicationName,
                        note: dose.slot.doseNote,
                        status: dose.slot.status,
                        readOnly: widget.readOnly,
                        onTake: () => _act(() => _viewModel.take(dose.slot)),
                        onSkip: () => _act(() => _viewModel.skip(dose.slot)),
                      ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  /// Doz anını 24 saatlik "HH:mm" olarak biçimler.
  String _formatTime(BuildContext context, DateTime value) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: true,
    );
  }
}

/// Günün tarihi ve "alınan / toplam" ilerleme özeti.
class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({
    required this.day,
    required this.taken,
    required this.total,
  });

  final DateTime day;
  final int taken;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final progress = l10n.todayProgress(taken, total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MaterialLocalizations.of(context).formatFullDate(day),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(progress, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: total == 0 ? 0 : taken / total,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          semanticsLabel: progress,
        ),
      ],
    );
  }
}

/// Tek bir dozu gösteren kart.
class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.time,
    required this.medicationName,
    required this.note,
    required this.status,
    required this.readOnly,
    required this.onTake,
    required this.onSkip,
  });

  final String time;
  final String medicationName;
  final String? note;

  /// Null ise doz bekliyor.
  final DoseStatus? status;

  /// Doğruysa "aldım / atla" düğmeleri gösterilmez.
  final bool readOnly;

  final VoidCallback onTake;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final note = this.note;

    // Sonuçlanmamış (bekleyen) ve kaçırılmış dozlar işaretlenebilir.
    final isActionable =
        !readOnly && (status == null || status == DoseStatus.missed);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: theme.textTheme.headlineSmall),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medicationName, style: theme.textTheme.titleMedium),
                      if (note != null)
                        Text(note, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StatusLabel(status: status),
            if (isActionable) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: onTake,
                      child: Text(l10n.actionTake),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onSkip,
                      child: Text(l10n.actionSkip),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Doz durumunu ikon, renk ve yazıyla gösteren etiket.
class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  /// Null ise doz bekliyor.
  final DoseStatus? status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final (icon, color, text) = switch (status) {
      DoseStatus.taken => (
          Icons.check_circle_outline,
          colors.primary,
          l10n.doseStatusTaken,
        ),
      DoseStatus.skipped => (
          Icons.remove_circle_outline,
          colors.onSurfaceVariant,
          l10n.doseStatusSkipped,
        ),
      DoseStatus.missed => (
          Icons.error_outline,
          colors.error,
          l10n.doseStatusMissed,
        ),
      null => (
          Icons.schedule,
          colors.onSurfaceVariant,
          l10n.doseStatusPending,
        ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(
          text,
          style: theme.textTheme.bodyLarge?.copyWith(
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