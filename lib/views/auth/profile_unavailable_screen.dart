// lib/views/auth/profile_unavailable_screen.dart
//
// "Profil yüklenemedi" ekranı.
//
// Oturum açık ama profil okunamadığında ya da yazılamadığında
// (AuthStatus.profileUnavailable) AuthGate bu ekranı gösterir. Kullanıcı
// retryLoadProfile ile yeniden deneyebilir ya da çıkış yapabilir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/localized_messages.dart';
import 'widgets/auth_form_layout.dart';

/// Profil yüklenemediğinde tekrar deneme ve çıkış seçenekleri sunan ekran.
class ProfileUnavailableScreen extends StatelessWidget {
  const ProfileUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<AuthViewModel>();
    final failure = viewModel.failure;
    final isBusy = viewModel.isBusy;

    return Scaffold(
      body: AuthFormLayout(
        title: l10n.profileUnavailableTitle,
        subtitle: l10n.profileUnavailableMessage,
        errorMessage:
            failure == null ? null : l10n.messageForAuthFailure(failure),
        footer: TextButton(
          onPressed: isBusy ? null : () => viewModel.signOut(),
          child: Text(l10n.signOut),
        ),
        children: [
          FilledButton(
            onPressed: isBusy ? null : () => viewModel.retryLoadProfile(),
            child: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}