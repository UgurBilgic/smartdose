// lib/views/care/invite_caregiver_screen.dart
//
// Hastanın "Bakıcı davet et" ekranı.
//
// Açılır açılmaz 24 saat geçerli, 6 haneli bir davet kodu oluşturur ve
// büyük harflerle gösterir. Hasta kodu bakıcısına söyler; bakıcı kendi
// uygulamasında "Hasta ekle" ile girer. "Yeni kod oluştur" yeni bir davet
// üretir. Durumu ekranın kendi InviteViewModel'i yönetir.
//
// [now] ve [random] testlerde saat ve kod üreteci yerine sahte değer
// takmak içindir.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../repositories/care_link_repository.dart';
import '../../viewmodels/invite_viewmodel.dart';

/// Bakıcı davet kodunu oluşturup gösteren ekran.
class InviteCaregiverScreen extends StatefulWidget {
  const InviteCaregiverScreen({
    super.key,
    required this.repository,
    required this.patientUid,
    required this.patientName,
    this.now,
    this.random,
  });

  /// Davetlerin yazıldığı repository.
  final CareLinkRepository repository;

  /// Hastanın kimliği.
  final String patientUid;

  /// Bakıcının listesinde görünecek hasta adı.
  final String patientName;

  /// Şimdiki zamanı üretir; verilmezse sistem saati kullanılır.
  final DateTime Function()? now;

  /// Kod üreteci; verilmezse güvenli rastgele üreteç kullanılır.
  final Random? random;

  @override
  State<InviteCaregiverScreen> createState() => _InviteCaregiverScreenState();
}

class _InviteCaregiverScreenState extends State<InviteCaregiverScreen> {
  late final InviteViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = InviteViewModel(
      repository: widget.repository,
      patientUid: widget.patientUid,
      patientName: widget.patientName,
      now: widget.now,
      random: widget.random,
    );
    unawaited(_viewModel.create());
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteCaregiver)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final invite = _viewModel.invite;
            switch (_viewModel.status) {
              case InviteStatus.idle:
              case InviteStatus.creating:
                return Center(
                  child: CircularProgressIndicator(semanticsLabel: l10n.loading),
                );
              case InviteStatus.failed:
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_outlined,
                            size: 48, color: theme.colorScheme.primary),
                        const SizedBox(height: 16),
                        Text(
                          l10n.inviteCreateFailed,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _viewModel.create,
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                );
              case InviteStatus.ready:
                final localizations = MaterialLocalizations.of(context);
                final expiresAt = invite!.expiresAt;
                final date = localizations.formatShortDate(expiresAt);
                final time = localizations.formatTimeOfDay(
                  TimeOfDay.fromDateTime(expiresAt),
                  alwaysUse24HourFormat: true,
                );
                final validUntil = '$date $time';
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      l10n.inviteInstructions,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 32),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Text(
                              l10n.inviteCodeLabel,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            SelectableText(
                              invite.code,
                              style: theme.textTheme.displayMedium?.copyWith(
                                letterSpacing: 8,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.inviteValidUntil(validUntil),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _viewModel.create,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.inviteNewCode),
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
