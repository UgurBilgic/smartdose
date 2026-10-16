// lib/views/home/home_placeholder_screen.dart
//
// Geçici ana ekran.
//
// AuthStatus.ready olduğunda AuthGate bu ekranı gösterir. Kullanıcıyı adıyla
// karşılar ve rolüne göre kısa bir açıklama yazar. Gerçek ana ekranlar
// (hasta: Bugün / İlaçlarım / İstatistik, bakıcı: Hastalarım / Bildirimler)
// ilgili fazlarda bu ekranın yerini alacaktır.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/enums/user_role.dart';
import '../../viewmodels/auth_viewmodel.dart';

/// Rol seçilmiş kullanıcının gördüğü geçici ana ekran.
class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final viewModel = context.watch<AuthViewModel>();
    final profile = viewModel.profile;

    // Rolü olmayan profil bu ekrana gelmez (AuthGate engeller); yine de
    // açıklama metni yalnızca bilinen roller için yazılır.
    final description = switch (profile?.role) {
      UserRole.patient => l10n.homePatientPlaceholder,
      UserRole.caregiver => l10n.homeCaregiverPlaceholder,
      null => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout),
            onPressed: viewModel.isBusy ? null : () => viewModel.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (profile != null)
                Text(
                  l10n.homeGreeting(profile.displayName),
                  style: theme.textTheme.headlineSmall,
                ),
              if (description != null) ...[
                const SizedBox(height: 8),
                Text(description, style: theme.textTheme.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}