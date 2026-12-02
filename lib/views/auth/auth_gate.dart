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
//  - ready: hasta için PatientShell, bakıcı için CaregiverHomeScreen
//
// Giriş <-> kayıt geçişi, oturum kapalıyken yaşayan yerel bir durumdur
// (Navigator.push kullanılmaz). Oturum açılıp kapanınca bu durum kendiliğinden
// sıfırlanır ve çıkıştan sonra her zaman giriş ekranı açılır.
//
// Ana ekranların ihtiyaç duyduğu repository'ler ağaçtaki Provider'dan
// okunur (app.dart sağlar). Bildirim servisi [notificationService] ile
// verilir; null ise bildirim planlanmaz.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums/user_role.dart';
import '../../models/user_profile.dart';
import '../../repositories/care_link_repository.dart';
import '../../repositories/dose_log_repository.dart';
import '../../repositories/drug_catalog_repository.dart';
import '../../repositories/medication_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../services/notification_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../care/caregiver_home_screen.dart';
import '../common/splash_screen.dart';
import '../home/patient_shell.dart';
import 'login_screen.dart';
import 'profile_unavailable_screen.dart';
import 'register_screen.dart';
import 'role_selection_screen.dart';

/// Bugün sekmesinin zamanı yenileme aralığı (kaçırılan doz, gün değişimi).
const Duration _todayRefreshInterval = Duration(minutes: 1);

/// Oturum durumuna göre kök ekranı seçen widget.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.notificationService});

  /// Doz hatırlatma bildirimleri; null ise bildirim planlanmaz.
  final NotificationService? notificationService;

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
      AuthStatus.ready => _ReadyHome(notificationService: notificationService),
    };
  }
}

/// Rolü seçilmiş kullanıcının ana ekranını rolüne göre seçer.
class _ReadyHome extends StatelessWidget {
  const _ReadyHome({this.notificationService});

  final NotificationService? notificationService;

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthViewModel, UserProfile?>(
      (viewModel) => viewModel.profile,
    );
    // ready durumunda profil ve rol her zaman vardır; yine de güvenli taraf.
    if (profile == null) return const SplashScreen();

    switch (profile.role) {
      case UserRole.patient:
        return PatientShell(
          medicationRepository: context.read<MedicationRepository>(),
          scheduleRepository: context.read<ScheduleRepository>(),
          doseLogRepository: context.read<DoseLogRepository>(),
          careLinkRepository: context.read<CareLinkRepository>(),
          drugCatalog: context.read<DrugCatalogRepository>(),
          uid: profile.id,
          patientName: profile.displayName,
          notificationService: notificationService,
          refreshInterval: _todayRefreshInterval,
        );
      case UserRole.caregiver:
        return CaregiverHomeScreen(
          careLinkRepository: context.read<CareLinkRepository>(),
          medicationRepository: context.read<MedicationRepository>(),
          scheduleRepository: context.read<ScheduleRepository>(),
          doseLogRepository: context.read<DoseLogRepository>(),
          caregiverUid: profile.id,
          onSignOut: () => context.read<AuthViewModel>().signOut(),
          refreshInterval: _todayRefreshInterval,
        );
      case null:
        return const SplashScreen();
    }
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