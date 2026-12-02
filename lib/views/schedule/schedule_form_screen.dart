// lib/views/schedule/schedule_form_screen.dart
//
// Doz planı ekleme ekranı.
//
// Bir ilaç için doz saatlerini, günleri, başlangıç ve isteğe bağlı bitiş
// tarihini ve doz notunu alır. Form durumu ve doğrulama ekranın kendi
// ScheduleFormViewModel'indedir. Doğrulama hataları ilk kaydetme
// denemesinden sonra görünür. Kayıt başarılı olunca ekran `true` sonucuyla
// kapanır.
//
// Saat seçici 24 saatlik biçimde açılır. Aynı saat ikinci kez eklenmek
// istenirse uyarı gösterilir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../repositories/schedule_repository.dart';
import '../../viewmodels/schedule_form_viewmodel.dart';

/// Bir ilaca doz planı eklenen ekran.
class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({
    super.key,
    required this.repository,
    required this.uid,
    required this.medicationId,
    required this.medicationName,
    this.now,
  });

  /// Planın kaydedileceği repository.
  final ScheduleRepository repository;

  /// Kullanıcının kimliği.
  final String uid;

  /// Planın bağlanacağı ilacın kimliği.
  final String medicationId;

  /// Başlıkta gösterilen ilaç adı.
  final String medicationName;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır (testler için).
  final DateTime Function()? now;

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  final _noteController = TextEditingController();
  late final ScheduleFormViewModel _viewModel;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _viewModel = ScheduleFormViewModel(
      repository: widget.repository,
      uid: widget.uid,
      medicationId: widget.medicationId,
      now: widget.now,
    )..addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Kayıt başarılı olunca ekranı kapatır.
  void _onViewModelChanged() {
    if (_viewModel.status == ScheduleSaveStatus.saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  /// Saat seçiciyi açar; seçilen saati ekler, aynı saat varsa uyarır.
  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    final added = _viewModel.addTime(picked.hour, picked.minute);
    if (!added) {
      final message = AppLocalizations.of(context).scheduleTimeDuplicate;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  /// Başlangıç tarihi seçiciyi açar.
  Future<void> _pickStartDate() async {
    final now = _now();
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 20, 12, 31);
    final current = _viewModel.startDate;
    final initial = current.isBefore(first)
        ? first
        : (current.isAfter(last) ? last : current);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) _viewModel.setStartDate(picked);
  }

  /// Bitiş tarihi seçiciyi açar; başlangıçtan önceki günler seçilemez.
  Future<void> _pickEndDate() async {
    final now = _now();
    final first = _viewModel.startDate;
    final last = DateTime(now.year + 20, 12, 31);
    final current = _viewModel.endDate;
    final initial = (current == null || current.isBefore(first))
        ? first
        : (current.isAfter(last) ? last : current);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last.isBefore(first) ? first : last,
    );
    if (picked != null) _viewModel.setEndDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dayLabels = [
      l10n.weekdayShortMon,
      l10n.weekdayShortTue,
      l10n.weekdayShortWed,
      l10n.weekdayShortThu,
      l10n.weekdayShortFri,
      l10n.weekdayShortSat,
      l10n.weekdayShortSun,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scheduleFormTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  final errors = _viewModel.visibleErrors;
                  final isBusy =
                      _viewModel.status == ScheduleSaveStatus.saving;
                  final dateFormat = MaterialLocalizations.of(context);
                  final endDate = _viewModel.endDate;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.medicationName,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      if (_viewModel.status == ScheduleSaveStatus.failed) ...[
                        _ErrorBox(message: l10n.scheduleSaveFailed),
                        const SizedBox(height: 16),
                      ],

                      // Doz saatleri
                      Text(
                        l10n.scheduleTimesLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final time in _viewModel.times)
                            Chip(
                              label: Text(time),
                              deleteButtonTooltipMessage: l10n.removeTime,
                              onDeleted: () => _viewModel.removeTime(time),
                            ),
                          OutlinedButton.icon(
                            onPressed: _addTime,
                            icon: const Icon(Icons.add_alarm),
                            label: Text(l10n.addTime),
                          ),
                        ],
                      ),
                      if (errors.contains(ScheduleFormError.timesRequired))
                        _FieldError(message: l10n.scheduleTimesRequired),
                      const SizedBox(height: 24),

                      // Günler
                      Text(
                        l10n.scheduleDaysLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var day = 1; day <= 7; day++)
                            FilterChip(
                              label: Text(dayLabels[day - 1]),
                              selected: _viewModel.days.contains(day),
                              onSelected: (_) => _viewModel.toggleDay(day),
                            ),
                        ],
                      ),
                      if (errors.contains(ScheduleFormError.daysRequired))
                        _FieldError(message: l10n.scheduleDaysRequired),
                      const SizedBox(height: 24),

                      // Tarih aralığı
                      InkWell(
                        key: const Key('startDateField'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: _pickStartDate,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.scheduleStartDateLabel,
                            suffixIcon:
                                const Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            dateFormat.formatCompactDate(_viewModel.startDate),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        key: const Key('endDateField'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: _pickEndDate,
                        child: InputDecorator(
                          isEmpty: endDate == null,
                          decoration: InputDecoration(
                            labelText: l10n.scheduleEndDateLabel,
                            errorText:
                                errors.contains(ScheduleFormError.endBeforeStart)
                                    ? l10n.scheduleEndBeforeStart
                                    : null,
                            suffixIcon: endDate == null
                                ? const Icon(Icons.calendar_today_outlined)
                                : IconButton(
                                    tooltip: l10n.clearEndDate,
                                    icon: const Icon(Icons.close),
                                    onPressed: () =>
                                        _viewModel.setEndDate(null),
                                  ),
                          ),
                          child: Text(
                            endDate == null
                                ? ''
                                : dateFormat.formatCompactDate(endDate),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Doz notu
                      TextField(
                        controller: _noteController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                            InputDecoration(labelText: l10n.doseNoteLabel),
                      ),
                      const SizedBox(height: 24),

                      FilledButton(
                        onPressed: isBusy
                            ? null
                            : () => _viewModel.save(
                                  doseNote: _noteController.text,
                                ),
                        child: isBusy
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: l10n.loading,
                                ),
                              )
                            : Text(l10n.saveSchedule),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bir bölümün altında gösterilen, ikon ve yazıyla hata satırı.
class _FieldError extends StatelessWidget {
  const _FieldError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// İkon ve yazıyla gösterilen hata kutusu.
class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: colors.onErrorContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: colors.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}