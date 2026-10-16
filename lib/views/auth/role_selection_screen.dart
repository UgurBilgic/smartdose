// lib/views/auth/role_selection_screen.dart
//
// Rol seçim ekranı (hasta / bakıcı).
//
// Kayıttan sonra AuthViewModel.status needsRole olduğunda AuthGate bu ekranı
// gösterir. Seçim AuthViewModel.selectRole ile kaydedilir; yönlendirmeyi
// AuthGate yapar. Çıkış bağlantısı, yanlış hesapla girenlerin takılmasını
// önler.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/enums/user_role.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/localized_messages.dart';
import 'widgets/auth_form_layout.dart';

/// Kullanıcının hasta ya da bakıcı rolünü seçtiği ekran.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<AuthViewModel>();
    final failure = viewModel.failure;
    final isBusy = viewModel.isBusy;

    return Scaffold(
      body: AuthFormLayout(
        title: l10n.roleSelectionTitle,
        subtitle: l10n.roleSelectionSubtitle,
        errorMessage:
            failure == null ? null : l10n.messageForAuthFailure(failure),
        footer: TextButton(
          onPressed: isBusy ? null : () => viewModel.signOut(),
          child: Text(l10n.signOut),
        ),
        children: [
          _RoleCard(
            icon: Icons.medication_outlined,
            title: l10n.rolePatient,
            description: l10n.rolePatientDescription,
            onTap: isBusy ? null : () => viewModel.selectRole(UserRole.patient),
          ),
          const SizedBox(height: 16),
          _RoleCard(
            icon: Icons.volunteer_activism_outlined,
            title: l10n.roleCaregiver,
            description: l10n.roleCaregiverDescription,
            onTap:
                isBusy ? null : () => viewModel.selectRole(UserRole.caregiver),
          ),
        ],
      ),
    );
  }
}

/// Tek bir rolü anlatan dokunulabilir kart.
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;

  /// Null ise kart devre dışıdır.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, size: 32, color: theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(description, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}