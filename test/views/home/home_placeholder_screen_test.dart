// test/views/home/home_placeholder_screen_test.dart
//
// HomePlaceholderScreen widget testleri: karşılama, role göre açıklama ve
// çıkış.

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
import 'package:smartdose/views/home/home_placeholder_screen.dart';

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

  @override
  Future<UserProfile?> getProfile(String uid) async => profiles[uid];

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

void main() {
  late _FakeAuthRepository authRepository;
  late AuthViewModel viewModel;

  setUp(() {
    authRepository = _FakeAuthRepository();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: _FakeUserRepository(),
      now: () => DateTime(2026, 1, 1, 9),
    );
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
  });

  /// Kayıt olup [role] seçer (ready durumu), sonra ekranı basar.
  Future<void> pumpScreen(WidgetTester tester, UserRole role) async {
    await viewModel.signUp(
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      password: 'gizli123',
    );
    await viewModel.selectRole(role);
    expect(viewModel.status, AuthStatus.ready);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: const HomePlaceholderScreen(),
        ),
      ),
    );
  }

  testWidgets('hasta kullanıcıyı adıyla karşılar ve hasta metnini gösterir',
      (tester) async {
    await pumpScreen(tester, UserRole.patient);

    expect(find.text('Merhaba, Ayşe'), findsOneWidget);
    expect(find.text('Bugünkü dozların burada görünecek.'), findsOneWidget);
  });

  testWidgets('bakıcı için bakıcı metnini gösterir', (tester) async {
    await pumpScreen(tester, UserRole.caregiver);

    expect(find.text('Merhaba, Ayşe'), findsOneWidget);
    expect(
      find.text(
        'Hastanı davet koduyla bağlayıp dozlarını izleme özelliği yakında '
        'eklenecek.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('çıkış düğmesi oturumu kapatır', (tester) async {
    await pumpScreen(tester, UserRole.patient);

    await tester.tap(find.byTooltip('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.signedOut);
  });
}