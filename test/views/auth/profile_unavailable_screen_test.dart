// test/views/auth/profile_unavailable_screen_test.dart
//
// ProfileUnavailableScreen widget testleri: metinler, başarılı ve başarısız
// yeniden deneme, meşgul durum ve çıkış.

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
import 'package:smartdose/views/auth/profile_unavailable_screen.dart';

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

  /// Doğruysa getProfile hata fırlatır.
  bool failGetProfile = false;

  /// Doluysa getProfile bu completer tamamlanana kadar bekler.
  Completer<void>? getProfileGate;

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final gate = getProfileGate;
    if (gate != null) await gate.future;
    if (failGetProfile) throw Exception('okunamadı');
    return profiles[uid];
  }

  @override
  Future<void> createProfile(UserProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {}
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

  /// Profil okunamayan bir kayıtla profileUnavailable durumuna gelir, sonra
  /// ekranı basar.
  Future<void> pumpScreen(WidgetTester tester) async {
    userRepository.failGetProfile = true;
    await viewModel.signUp(
      displayName: 'Ayşe',
      email: 'ayse@ornek.com',
      password: 'gizli123',
    );
    expect(viewModel.status, AuthStatus.profileUnavailable);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: const ProfileUnavailableScreen(),
        ),
      ),
    );
  }

  testWidgets('başlık, açıklama ve düğmeler görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Profilin yüklenemedi'), findsOneWidget);
    expect(find.text('Bağlantını kontrol edip tekrar dene.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
    expect(find.text('Çıkış yap'), findsOneWidget);
  });

  testWidgets('başarılı yeniden deneme durumu needsRole yapar',
      (tester) async {
    await pumpScreen(tester);
    userRepository.failGetProfile = false;

    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.needsRole);
  });

  testWidgets('başarısız yeniden deneme durumu korur', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.profileUnavailable);
  });

  testWidgets('işlem sürerken düğmeler devre dışı kalır', (tester) async {
    await pumpScreen(tester);
    userRepository.getProfileGate = Completer<void>();

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();

    final retry = tester.widget<FilledButton>(find.byType(FilledButton));
    final signOut = tester.widget<TextButton>(find.byType(TextButton));
    expect(retry.onPressed, isNull);
    expect(signOut.onPressed, isNull);

    userRepository.getProfileGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('çıkış bağlantısı oturumu kapatır', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(viewModel.status, AuthStatus.signedOut);
  });
}