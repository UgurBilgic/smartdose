// test/views/auth/role_selection_screen_test.dart
//
// RoleSelectionScreen widget testleri: kartlar, rol kaydı, hata, meşgul
// durum ve çıkış.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';
import 'package:smartdose/views/auth/role_selection_screen.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) async =>
      AuthUser(uid: 'uid-1', email: email);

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

  /// updateRole çağrılarının kaydı.
  final List<UserRole> updateRoleCalls = [];

  /// Doluysa updateRole bu hatayı fırlatır.
  Exception? updateRoleFailure;

  /// Doluysa updateRole bu completer tamamlanana kadar bekler.
  Completer<void>? updateRoleGate;

  @override
  Future<UserProfile?> getProfile(String uid) async => profiles[uid];

  @override
  Future<void> createProfile(UserProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {
    updateRoleCalls.add(role);
    final failure = updateRoleFailure;
    if (failure != null) throw failure;
    final gate = updateRoleGate;
    if (gate != null) await gate.future;
    final profile = profiles[uid];
    if (profile != null) profiles[uid] = profile.copyWith(role: role);
  }
}

void main() {
  late _FakeAuthRepository authRepository;
  late _FakeUserRepository userRepository;
  late AuthViewModel viewModel;

  setUp(() {
    authRepository = _FakeAuthRepository();
    userRepository = _FakeUserRepository();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: userRepository,
      now: () => DateTime(2026, 1, 1, 9),
    );
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
  });

  /// Kayıt olup needsRole durumuna gelir, sonra ekranı basar.
  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await viewModel.signUp(
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      password: 'gizli123',
    );
    expect(viewModel.status, AuthStatus.needsRole);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: const RoleSelectionScreen(),
        ),
      ),
    );
  }

  testWidgets('başlık ve iki rol kartı görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Rolünü seç'), findsOneWidget);
    expect(find.text('Hasta'), findsOneWidget);
    expect(find.text('Bakıcı'), findsOneWidget);
    expect(find.text('Çıkış yap'), findsOneWidget);
  });

  testWidgets('hasta kartı rolü kaydeder', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Hasta'));
    await tester.pumpAndSettle();

    expect(userRepository.profiles['uid-1']?.role, UserRole.patient);
    expect(viewModel.status, AuthStatus.ready);
  });

  testWidgets('bakıcı kartı rolü kaydeder', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Bakıcı'));
    await tester.pumpAndSettle();

    expect(userRepository.profiles['uid-1']?.role, UserRole.caregiver);
    expect(viewModel.status, AuthStatus.ready);
  });

  testWidgets('kayıt hatası hata kutusunda gösterilir', (tester) async {
    await pumpScreen(tester);
    userRepository.updateRoleFailure = Exception('yazılamadı');

    await tester.tap(find.text('Hasta'));
    await tester.pumpAndSettle();

    expect(find.text('Bir şeyler ters gitti. Lütfen tekrar dene.'),
        findsOneWidget);
    expect(viewModel.status, AuthStatus.needsRole);
  });

  testWidgets('işlem sürerken ikinci dokunuş yok sayılır', (tester) async {
    await pumpScreen(tester);
    userRepository.updateRoleGate = Completer<void>();

    await tester.tap(find.text('Hasta'));
    await tester.pump();
    await tester.tap(find.text('Bakıcı'));
    await tester.pump();

    expect(userRepository.updateRoleCalls, [UserRole.patient]);

    userRepository.updateRoleGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('çıkış bağlantısı oturumu kapatır', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.signedOut);
  });
}