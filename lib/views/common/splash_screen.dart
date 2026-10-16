// lib/views/common/splash_screen.dart
//
// Açılış ekranı.
//
// AuthViewModel.status initializing iken (ilk oturum olayı bekleniyor ya da
// profil yükleniyor) AuthGate bu ekranı gösterir. Yalnızca uygulama adını ve
// bir yükleme göstergesini çizer; ViewModel'e bağımlı değildir.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Oturum durumu belirlenirken gösterilen yükleme ekranı.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.appTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 24),
              CircularProgressIndicator(semanticsLabel: l10n.loading),
            ],
          ),
        ),
      ),
    );
  }
}