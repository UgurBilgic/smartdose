// lib/views/stats/stats_screen.dart
//
// "İstatistik" ekranı.
//
// Son 7 günün uyumunu gösterir: üstte haftalık uyum yüzdesi ve alınan,
// atlanan, kaçırılan doz sayıları; altta gün gün "alınan / sonuçlanmış doz"
// çubukları. Sonuçlanmış doz yoksa boş durum görünür. Durumu ekranın kendi
// StatsViewModel'i yönetir. Durumlar renkle birlikte ikon ve yazıyla
// gösterilir. [refreshInterval] testlerde verilmez.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../viewmodels/stats_viewmodel.dart';

/// Haftalık uyum istatistiğini gösteren ekran.
class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.scheduleRepository,
    required this.doseLogRepository,
    required this.uid,
    this.now,
    this.refreshInterval,
  });

  /// Doz planlarının okunduğu repository.
  final ScheduleRepository scheduleRepository;

  /// Doz kayıtlarının okunduğu repository.
  final DoseLogRepository doseLogRepository;

  /// Kullanıcının kimliği.
  final String uid;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// ViewModel'in zamanı yenileme aralığı; null ise yenilenmez.
  final Duration? refreshInterval;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final StatsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = StatsViewModel(
      scheduleRepository: widget.scheduleRepository,
      doseLogRepository: widget.doseLogRepository,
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final weekdayLabels = [
      l10n.weekdayShortMon,
      l10n.weekdayShortTue,
      l10n.weekdayShortWed,
      l10n.weekdayShortThu,
      l10n.weekdayShortFri,
      l10n.weekdayShortSat,
      l10n.weekdayShortSun,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statistics)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            switch (_viewModel.status) {
              case StatsStatus.loading:
                return Center(
                  child: CircularProgressIndicator(semanticsLabel: l10n.loading),
                );
              case StatsStatus.error:
                return _MessageView(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.statsLoadFailed,
                  action: FilledButton(
                    onPressed: _viewModel.retry,
                    child: Text(l10n.retry),
                  ),
                );
              case StatsStatus.ready:
                if (_viewModel.resolvedTotal == 0) {
                  return _MessageView(
                    icon: Icons.bar_chart_outlined,
                    message: l10n.statisticsPlaceholder,
                    hint: l10n.statsNoDataHint,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _SummaryCard(
                      percent: _viewModel.adherencePercent ?? 0,
                      taken: _viewModel.takenTotal,
                      skipped: _viewModel.skippedTotal,
                      missed: _viewModel.missedTotal,
                    ),
                    const SizedBox(height: 24),
                    Text(l10n.statsLast7Days, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    for (final day in _viewModel.days)
                      _DayRow(
                        label: weekdayLabels[day.day.weekday - 1],
                        stats: day,
                      ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }
}

/// Haftalık uyum yüzdesi ve doz sayıları kartı.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.percent,
    required this.taken,
    required this.skipped,
    required this.missed,
  });

  final int percent;
  final int taken;
  final int skipped;
  final int missed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final percentText = l10n.statsAdherencePercent(percent);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.statsWeeklyAdherence, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(percentText, style: theme.textTheme.headlineLarge),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: percent / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              semanticsLabel: '${l10n.statsWeeklyAdherence}: $percentText',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _CountTile(
                    icon: Icons.check_circle_outline,
                    color: colors.primary,
                    count: taken,
                    label: l10n.doseStatusTaken,
                  ),
                ),
                Expanded(
                  child: _CountTile(
                    icon: Icons.remove_circle_outline,
                    color: colors.onSurfaceVariant,
                    count: skipped,
                    label: l10n.doseStatusSkipped,
                  ),
                ),
                Expanded(
                  child: _CountTile(
                    icon: Icons.error_outline,
                    color: colors.error,
                    count: missed,
                    label: l10n.doseStatusMissed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// İkon, sayı ve etiketten oluşan küçük özet.
class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.icon,
    required this.color,
    required this.count,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(icon, color: color),
        const SizedBox(height: 4),
        Text('$count', style: theme.textTheme.headlineSmall),
        Text(label, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// Bir günün "alınan / sonuçlanmış" çubuğu.
class _DayRow extends StatelessWidget {
  const _DayRow({required this.label, required this.stats});

  final String label;
  final DayStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved = stats.resolved;
    final countText = resolved == 0 ? '–' : '${stats.taken}/$resolved';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(label, style: theme.textTheme.bodyLarge),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: resolved == 0 ? 0 : stats.taken / resolved,
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
              semanticsLabel: '$label $countText',
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 48,
            child: Text(
              countText,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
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