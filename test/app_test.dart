// test/app_test.dart
//
// SmartDoseApp testleri: DEBUG bandı yok, oturum durumuna göre ilk ekran.
// Repository'ler elle yazılmış fake'lerdir; Firebase başlatılmaz.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/app.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/views/auth/login_screen.dart';
import 'package:smartdose/views/common/splash_screen.dart';
import 'package:smartdose/views/home/patient_shell.dart';
import 'package:smartdose/views/today/today_screen.dart';

import 'helpers/fake_repositories.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si.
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

  @override
  Future<UserProfile?> getProfile(String uid) async => profiles[uid];

  @override
  Future<void> createProfile(UserProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {}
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
  late _FakeAuthRepository authRepository;
  late _FakeUserRepository userRepository;

  setUp(() {
    authRepository = _FakeAuthRepository();
    userRepository = _FakeUserRepository();
  });

  tearDown(() {
    authRepository.dispose();
  });

  Future<void> pumpApp(WidgetTester tester) {
    return tester.pumpWidget(
      SmartDoseApp(
        authRepository: authRepository,
        userRepository: userRepository,
        medicationRepository: _FakeMedicationRepository(),
        scheduleRepository: FakeScheduleRepository(),
        doseLogRepository: FakeDoseLogRepository(),
        careLinkRepository: FakeCareLinkRepository(),
        drugCatalogRepository: FakeDrugCatalogRepository(),
      ),
    );
  }

  testWidgets('DEBUG bandı kapalıdır', (tester) async {
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
  });

  testWidgets('oturum olayı gelmeden açılış, oturum yoksa giriş görünür',
      (tester) async {
    await pumpApp(tester);
    expect(find.byType(SplashScreen), findsOneWidget);

    authRepository.emit(null);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('kayıtlı oturum ve hasta rolü varsa hasta kabuğu açılır',
      (tester) async {
    userRepository.profiles['uid-1'] = UserProfile(
      id: 'uid-1',
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      createdAt: DateTime(2026, 1, 1, 9),
      role: UserRole.patient,
    );
    await pumpApp(tester);

    authRepository.emit(const AuthUser(uid: 'uid-1', email: 'ayse@ornek.com'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientShell), findsOneWidget);
    expect(find.byType(TodayScreen), findsOneWidget);
  });
}