// lib/views/medications/medication_form_screen.dart
//
// İlaç onay/ekleme ekranı.
//
// Karekoddan gelen bilgi ([scanData]) varsa GTIN, seri no ve parti no salt
// okunur bir kartta gösterilir, son kullanma tarihi önceden doldurulur.
// [drugCatalog] verilmişse ilaç adı ve etken madde GTIN ile TİTCK
// kataloğundan bulunup boş alanlara yazılır; bulunamazsa elle girilir.
// [scanData] yoksa ekran elle ekleme formu olarak çalışır.
//
// Kaydetme mantığı ekranın kendi MedicationFormViewModel'indedir. Kayıt
// başarılı olunca ekran `true` sonucuyla kapanır.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/utils/gs1_parser.dart';
import '../../core/utils/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../repositories/drug_catalog_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../viewmodels/medication_form_viewmodel.dart';
import '../common/localized_messages.dart';

/// İlaç bilgilerinin onaylanıp kaydedildiği ekran.
class MedicationFormScreen extends StatefulWidget {
  const MedicationFormScreen({
    super.key,
    required this.repository,
    required this.uid,
    this.scanData,
    this.drugCatalog,
    this.now,
  });

  /// İlacın kaydedileceği repository.
  final MedicationRepository repository;

  /// İlacın sahibi olan kullanıcının kimliği.
  final String uid;

  /// Karekoddan okunan bilgi; elle eklemede null.
  final Gs1Data? scanData;

  /// GTIN'den ilaç adı bulan katalog; null ise ad aranmaz.
  final DrugCatalogRepository? drugCatalog;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır (testler için).
  final DateTime Function()? now;

  @override
  State<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends State<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ingredientController = TextEditingController();
  late final MedicationFormViewModel _viewModel;

  /// Formdan kaydedilen son kullanma tarihi.
  DateTime? _expiryDate;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _viewModel = MedicationFormViewModel(
      repository: widget.repository,
      uid: widget.uid,
      scanData: widget.scanData,
      catalog: widget.drugCatalog,
      now: widget.now,
    )..addListener(_onViewModelChanged);
    unawaited(_viewModel.lookUpScannedDrug().then((_) => _applyCatalogInfo()));
  }

  /// Katalogda bulunan ad ve etken maddeyi, kullanıcı henüz yazmadıysa
  /// alanlara yazar.
  void _applyCatalogInfo() {
    final info = _viewModel.catalogInfo;
    if (!mounted || info == null) return;

    if (_nameController.text.trim().isEmpty) {
      _nameController.text = info.name;
    }
    final ingredient = info.activeIngredient;
    if (ingredient != null && _ingredientController.text.trim().isEmpty) {
      _ingredientController.text = ingredient;
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    _nameController.dispose();
    _ingredientController.dispose();
    super.dispose();
  }

  /// Kayıt başarılı olunca ekranı kapatır.
  void _onViewModelChanged() {
    if (_viewModel.status == MedicationSaveStatus.saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  /// Formu doğrular, geçerliyse kaydeder.
  Future<void> _submit() async {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    FocusScope.of(context).unfocus();
    await _viewModel.save(
      name: _nameController.text,
      activeIngredient: _ingredientController.text,
      expiryDate: _expiryDate!,
    );
  }

  /// Tarih seçiciyi açar; seçilen tarihi alana yazar.
  Future<void> _pickDate(FormFieldState<DateTime> state) async {
    final now = _now();
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 20, 12, 31);
    final current = state.value;
    final initial =
        (current != null && !current.isBefore(first) && !current.isAfter(last))
            ? current
            : DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) state.didChange(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scan = widget.scanData;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.medicationFormTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  final status = _viewModel.status;
                  final isBusy = status == MedicationSaveStatus.saving;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (scan != null) ...[
                        _ScannedInfoCard(data: scan),
                        const SizedBox(height: 24),
                      ],
                      if (_viewModel.catalogChecked) ...[
                        _CatalogHint(found: _viewModel.catalogInfo != null),
                        const SizedBox(height: 16),
                      ],
                      if (status == MedicationSaveStatus.failed) ...[
                        _ErrorBox(message: l10n.medicationSaveFailed),
                        const SizedBox(height: 16),
                      ],
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.medicationNameLabel,
                              ),
                              validator: (value) =>
                                  (value == null || value.trim().isEmpty)
                                      ? l10n.messageForValidation(
                                          ValidationError.required,
                                        )
                                      : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _ingredientController,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: l10n.activeIngredientLabel,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FormField<DateTime>(
                              initialValue: scan?.expiryDate,
                              onSaved: (value) => _expiryDate = value,
                              validator: (value) => value == null
                                  ? l10n.messageForValidation(
                                      ValidationError.required,
                                    )
                                  : null,
                              builder: (state) {
                                final value = state.value;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(
                                    12,
                                  ),
                                  onTap: () => _pickDate(state),
                                  child: InputDecorator(
                                    isEmpty: value == null,
                                    decoration: InputDecoration(
                                      labelText: l10n.expiryDateLabel,
                                      errorText: state.errorText,
                                      suffixIcon: const Icon(
                                        Icons.calendar_today_outlined,
                                      ),
                                    ),
                                    child: Text(
                                      value == null
                                          ? ''
                                          : MaterialLocalizations.of(context)
                                              .formatCompactDate(value),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: isBusy ? null : _submit,
                              child: isBusy
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        semanticsLabel: l10n.loading,
                                      ),
                                    )
                                  : Text(l10n.saveMedication),
                            ),
                          ],
                        ),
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

/// Katalog aramasının sonucunu ikon ve yazıyla bildiren satır.
class _CatalogHint extends StatelessWidget {
  const _CatalogHint({required this.found});

  /// İlaç katalogda bulundu mu.
  final bool found;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color =
        found ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          found ? Icons.auto_awesome_outlined : Icons.info_outline,
          size: 20,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            found ? l10n.catalogPrefilled : l10n.catalogNotFound,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Karekoddan okunan bilgileri salt okunur gösteren kart.
class _ScannedInfoCard extends StatelessWidget {
  const _ScannedInfoCard({required this.data});

  final Gs1Data data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.scannedInfoTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _InfoRow(label: l10n.gtinLabel, value: data.gtin),
            if (data.serialNumber != null)
              _InfoRow(label: l10n.serialNumberLabel, value: data.serialNumber!),
            if (data.batchNumber != null)
              _InfoRow(label: l10n.batchNumberLabel, value: data.batchNumber!),
          ],
        ),
      ),
    );
  }
}

/// "Etiket: değer" satırı.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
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