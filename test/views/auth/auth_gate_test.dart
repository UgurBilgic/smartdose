// test/views/auth/auth_gate_test.dart
//
// AuthGate widget testleri: her AuthStatus için doğru ekran, rolüne göre ana
// ekran, giriş <-> kayıt geçişi ve çıkıştan sonra giriş ekranına dönüş.
//
// Not: AuthViewModel akışı dinlediği için test gövdesinde (sahte zaman
// bölgesinde) kurulur; setUp içinde kurulursa akış olayları pump ile işlenmez.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/care_link_repository.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/drug_catalog_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';
import 'package:smartdose/views/auth/auth_gate.dart';
import 'package:smartdose/views/auth/login_screen.dart';
import 'package:smartdose/views/auth/profile_unavailable_screen.dart';
import 'package:smartdose/views/auth/register_screen.dart';
import 'package:smartdose/views/auth/role_selection_screen.dart';
import 'package:smartdose/views/care/caregiver_home_screen.dart';
import 'package:smartdose/views/common/splash_screen.dart';
import 'package:smartdose/views/home/patient_shell.dart';
import 'package:smartdose/views/today/today_screen.dart';

import '../../helpers/fake_repositories.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si. Oturum olaylarını
/// testler [emit] ile üretir.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  /// Oturum olayı yayar (null = oturum yok).
  void emit(AuthUser? user) => _controller.add(user);

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) {
    throw UnimplementedError('Bu testlerde kullanılmaz.');
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    throw UnimplementedError('Bu testlerde kullanılmaz.');
  }

  @override
  Future<void> signOut() async {}

  /// close() sonucu beklenmez (aksi halde tearDown zaman aşımına uğrar).
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Elle yazılmış sahte kullanıcı profili repository'si.
class _FakeUserRepository implements UserRepository {
  final Map<String, UserProfile> profiles = {};

  /// Doğruysa getProfile hata fırlatır.
  bool failGetProfile = false;

  @override
  Future<UserProfile?> getProfile(String uid) async {
    if (failGetProfile) throw Exception('okunamadı');
    return profiles[uid];
  }

  @override
  Future<void> createProfile(UserProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {
    final profile = profiles[uid];
    if (profile != null) profiles[uid] = profile.copyWith(role: role);
  }
}

/// Elle yazılmış sahte ilaç repository'si: akış hemen boş liste yayar.
class _FakeMedicationRepository implements MedicationRepository {
  @override
  String newId(String uid) => 'med-new';

  @override
  Stream<List<Medication>> watchAll(String uid) =>
      Stream<List<Medication>>.value(const []);

  @override
  Future<void> save(String uid, Medication medication) async {}

  @override
  Future<void> delete(String uid, String medicationId) async {}
}

void main() {
  const user = AuthUser(uid: 'uid-1', email: 'ayse@ornek.com');

  late _FakeAuthRepository authRepository;
  late _FakeUserRepository userRepository;

  setUp(() {
    authRepository = _FakeAuthRepository();
    userRepository = _FakeUserRepository();
  });

  tearDown(() {
    authRepository.dispose();
  });

  /// Rolü seçilmiş bir profili fake repository'ye koyar.
  void seedReadyProfile({UserRole role = UserRole.patient}) {
    userRepository.profiles['uid-1'] = UserProfile(
      id: 'uid-1',
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      createdAt: DateTime(2026, 1, 1, 9),
      role: role,
    );
  }

  /// ViewModel'i test gövdesinde kurup kapıyı basar.
  Future<void> pumpGate(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: userRepository,
      now: () => DateTime(2026, 1, 1, 9),
    );
    addTearDown(viewModel.dispose);

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiProvider(
          providers: [
            Provider<MedicationRepository>.value(
              value: _FakeMedicationRepository(),
            ),
            Provider<ScheduleRepository>.value(value: FakeScheduleRepository()),
            Provider<DoseLogRepository>.value(value: FakeDoseLogRepository()),
            Provider<CareLinkRepository>.value(
              value: FakeCareLinkRepository(),
            ),
            Provider<DrugCatalogRepository>.value(
              value: FakeDrugCatalogRepository(),
            ),
            ChangeNotifierProvider<AuthViewModel>.value(value: viewModel),
          ],
          child: const AuthGate(),
        ),
      ),
    );
  }

  /// Oturum olayı yayar ve ekranın yerleşmesini bekler.
  Future<void> emit(WidgetTester tester, AuthUser? value) async {
    authRepository.emit(value);
    await tester.pumpAndSettle();
  }

  testWidgets('ilk oturum olayı gelene kadar açılış ekranı görünür',
      (tester) async {
    await pumpGate(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('oturum yoksa giriş ekranı görünür', (tester) async {
    await pumpGate(tester);
    await emit(tester, null);

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('giriş ve kayıt ekranları arasında geçiş yapılır',
      (tester) async {
    await pumpGate(tester);
    await emit(tester, null);

    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.text('Zaten hesabın var mı? Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('profili olmayan oturum rol seçim ekranını açar',
      (tester) async {
    await pumpGate(tester);
    await emit(tester, user);

    expect(find.byType(RoleSelectionScreen), findsOneWidget);
  });

  testWidgets('profil okunamazsa profil yüklenemedi ekranı görünür',
      (tester) async {
    userRepository.failGetProfile = true;
    await pumpGate(tester);
    await emit(tester, user);

    expect(find.byType(ProfileUnavailableScreen), findsOneWidget);
  });

  testWidgets('rolü hasta olan kullanıcı için hasta kabuğu açılır',
      (tester) async {
    seedReadyProfile();
    await pumpGate(tester);
    await emit(tester, user);

    expect(find.byType(PatientShell), findsOneWidget);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('rolü bakıcı olan kullanıcı için Hastalarım ekranı açılır',
      (tester) async {
    seedReadyProfile(role: UserRole.caregiver);
    await pumpGate(tester);
    await emit(tester, user);

    expect(find.byType(CaregiverHomeScreen), findsOneWidget);
    expect(find.byType(PatientShell), findsNothing);
  });

  testWidgets('çıkıştan sonra kayıt ekranı değil giriş ekranı açılır',
      (tester) async {
    seedReadyProfile();
    await pumpGate(tester);
    await emit(tester, null);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await emit(tester, user);
    expect(find.byType(PatientShell), findsOneWidget);

    await emit(tester, null);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
  });
}