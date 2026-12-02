// lib/views/care/caregiver_home_screen.dart
//
// Bakıcının ana ekranı: "Hastalarım".
//
// Bağlı hastaları listeler (yükleniyor, boş, liste, hata). "Hasta ekle"
// düğmesi davet kodu penceresini açar; kod girilince bağlantı kurulur ve
// sonuç alt bilgi çubuğunda (SnackBar) gösterilir. Bir hastaya dokununca
// CaregiverPatientScreen açılır (dozlar ve istatistik, salt okunur).
// Çubuktaki düğmeyle çıkış yapılır.
//
// Durumu ekranın kendi CaregiverHomeViewModel'i yönetir. [now] ve
// [refreshInterval] testlerde saat yerine sahte değer takmak içindir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/care_link.dart';
import '../../repositories/care_link_repository.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../viewmodels/caregiver_home_viewmodel.dart';
import '../common/localized_messages.dart';
import 'caregiver_patient_screen.dart';

/// Bakıcının bağlı hastalarını listeleyen ana ekran.
class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({
    super.key,
    required this.careLinkRepository,
    required this.medicationRepository,
    required this.scheduleRepository,
    required this.doseLogRepository,
    required this.caregiverUid,
    required this.onSignOut,
    this.now,
    this.refreshInterval,
  });

  /// Bağlantıların okunduğu ve yazıldığı repository.
  final CareLinkRepository careLinkRepository;

  /// Hastanın ilaçlarının okunduğu repository.
  final MedicationRepository medicationRepository;

  /// Hastanın doz planlarının okunduğu repository.
  final ScheduleRepository scheduleRepository;

  /// Hastanın doz kayıtlarının okunduğu repository.
  final DoseLogRepository doseLogRepository;

  /// Bakıcının kimliği.
  final String caregiverUid;

  /// Çıkış düğmesine dokunulunca çağrılır.
  final VoidCallback onSignOut;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// Hasta ekranlarının zamanı yenileme aralığı; null ise yenilenmez.
  final Duration? refreshInterval;

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  late final CaregiverHomeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = CaregiverHomeViewModel(
      repository: widget.careLinkRepository,
      caregiverUid: widget.caregiverUid,
      now: widget.now,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Kod penceresini açar; kod girilirse bağlanır ve sonucu gösterir.
  Future<void> _addPatient() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _InviteCodeDialog(),
    );
    if (code == null || !mounted) return;

    final patientName = await _viewModel.link(code);
    if (!mounted) return;

    final l10n = AppLocalizations.of(context);
    final failure = _viewModel.linkFailure;
    final message = patientName != null
        ? l10n.linkSuccess(patientName)
        : failure != null
            ? l10n.messageForCareLinkFailure(failure)
            : null;
    _viewModel.clearLinkFailure();
    if (message == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Hastanın doz ve istatistik ekranını açar.
  void _openPatient(CareLink link) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CaregiverPatientScreen(
          link: link,
          medicationRepository: widget.medicationRepository,
          scheduleRepository: widget.scheduleRepository,
          doseLogRepository: widget.doseLogRepository,
          now: widget.now,
          refreshInterval: widget.refreshInterval,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.caregiverHomeTitle),
        actions: [
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout),
            onPressed: widget.onSignOut,
          ),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => FloatingActionButton.extended(
          onPressed: _viewModel.isLinking ? null : _addPatient,
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(l10n.addPatient),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            switch (_viewModel.status) {
              case CaregiverHomeStatus.loading:
                return Center(
                  child: CircularProgressIndicator(semanticsLabel: l10n.loading),
                );
              case CaregiverHomeStatus.error:
                return _MessageView(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.caregiverLoadFailed,
                  action: FilledButton(
                    onPressed: _viewModel.retry,
                    child: Text(l10n.retry),
                  ),
                );
              case CaregiverHomeStatus.ready:
                final links = _viewModel.links;
                if (links.isEmpty) {
                  return _MessageView(
                    icon: Icons.group_outlined,
                    message: l10n.caregiverEmpty,
                    hint: l10n.caregiverEmptyHint,
                  );
                }
                return ListView.builder(
                  // Alttaki kayan düğmenin son kartı kapatmaması için boşluk.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: links.length,
                  itemBuilder: (context, index) {
                    final link = links[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(Icons.person_outline),
                        title: Text(link.patientName),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openPatient(link),
                      ),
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

/// Davet kodunun girildiği pencere; "Bağlan" girilen metni döndürür.
class _InviteCodeDialog extends StatefulWidget {
  const _InviteCodeDialog();

  @override
  State<_InviteCodeDialog> createState() => _InviteCodeDialogState();
}

class _InviteCodeDialogState extends State<_InviteCodeDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.addPatient),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l10n.inviteCodeLabel,
          hintText: l10n.inviteCodeHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.linkAction),
        ),
      ],
    );
  }
}

/// Ortalanmış ikon, mesaj ve isteğe bağlı ipucu ya da eylem.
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
    final hint = this.hint;
    final action = this.action;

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
                hint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
