// lib/views/auth/auth_gate.dart
//
// Kök ekran seçici.
//
// AuthViewModel.status değerine göre hangi ekranın gösterileceğine karar verir.
// Ayrı bir rota tablosu yoktur; yönlendirme tamamen durum tabanlıdır:
//  - initializing: SplashScreen
//  - signedOut: giriş ya da kayıt ekranı
//  - profileUnavailable: ProfileUnavailableScreen
//  - needsRole: RoleSelectionScreen
//  - ready: hasta için PatientShell, bakıcı için HomePlaceholderScreen
//
// Giriş <-> kayıt geçişi, oturum kapalıyken yaşayan yerel bir durumdur
// (Navigator.push kullanılmaz). Oturum açılıp kapanınca bu durum kendiliğinden
// sıfırlanır ve çıkıştan sonra her zaman giriş ekranı açılır.
//
// Hasta kabuğunun ihtiyaç duyduğu MedicationRepository, ağaçtaki Provider'dan
// okunur (app.dart sağlar).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums/user_role.dart';
import '../../models/user_profile.dart';
import '../../repositories/medication_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/splash_screen.dart';
import '../home/home_placeholder_screen.dart';
import '../home/patient_shell.dart';
import 'login_screen.dart';
import 'profile_unavailable_screen.dart';
import 'register_screen.dart';
import 'role_selection_screen.dart';

/// Oturum durumuna göre kök ekranı seçen widget.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthViewModel, AuthStatus>(
      (viewModel) => viewModel.status,
    );

    return switch (status) {
      AuthStatus.initializing => const SplashScreen(),
      AuthStatus.signedOut => const _SignedOutFlow(),
      AuthStatus.profileUnavailable => const ProfileUnavailableScreen(),
      AuthStatus.needsRole => const RoleSelectionScreen(),
      AuthStatus.ready => const _ReadyHome(),
    };
  }
}

/// Rolü seçilmiş kullanıcının ana ekranını rolüne göre seçer.
class _ReadyHome extends StatelessWidget {
  const _ReadyHome();

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthViewModel, UserProfile?>(
      (viewModel) => viewModel.profile,
    );
    final role = profile?.role;

    if (profile != null && role == UserRole.patient) {
      return PatientShell(
        repository: context.read<MedicationRepository>(),
        uid: profile.id,
      );
    }
    // Bakıcı ekranları 2. turda yazılacak; o zamana kadar yer tutucu.
    return const HomePlaceholderScreen();
  }
}

/// Oturum kapalıyken giriş ve kayıt ekranları arasında geçişi yönetir.
///
/// Yalnızca signedOut durumunda ağaçta bulunduğu için, oturum açılıp
/// kapandığında durumu sıfırlanır (her zaman giriş ekranıyla başlar).
class _SignedOutFlow extends StatefulWidget {
  const _SignedOutFlow();

  @override
  State<_SignedOutFlow> createState() => _SignedOutFlowState();
}

class _SignedOutFlowState extends State<_SignedOutFlow> {
  bool _showRegister = false;

  void _setShowRegister(bool value) {
    setState(() => _showRegister = value);
  }

  @override
  Widget build(BuildContext context) {
    if (_showRegister) {
      return RegisterScreen(onGoToLogin: () => _setShowRegister(false));
    }
    return LoginScreen(onGoToRegister: () => _setShowRegister(true));
  }
}