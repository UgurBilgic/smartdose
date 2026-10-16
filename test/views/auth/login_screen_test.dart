// test/views/auth/login_screen_test.dart
//
// LoginScreen widget testleri: boş form, geçersiz e-posta, başarılı gönderim,
// sunucu hatası, meşgul durum ve kayıt bağlantısı.
//
// Gerçek AuthViewModel kullanılır; repository'ler elle yazılmış fake'lerdir.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartdose/core/errors/auth_failure.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';
import 'package:smartdose/views/auth/login_screen.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  /// signIn çağrılarının (e-posta, şifre) kaydı.
  final List<({String email, String password})> signInCalls = [];

  /// Doluysa signIn bu hatayı fırlatır.
  AuthFailure? signInFailure;

  /// Doluysa signIn bu completer tamamlanana kadar bekler.
  Completer<AuthUser>? signInGate;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls.add((email: email, password: password));
    final failure = signInFailure;
    if (failure != null) throw failure;
    final gate = signInGate;
    if (gate != null) return gate.future;
    return AuthUser(uid: 'uid-1', email: email);
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) {
    throw UnimplementedError('Bu testlerde kullanılmaz.');
  }

  @override
  Future<void> signOut() async {}

  /// Dinleyicisi olmayan controller'ın close() sonucu beklenmez (aksi halde
  /// tearDown zaman aşımına uğrar).
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Elle yazılmış sahte kullanıcı profili repository'si.
class _FakeUserRepository implements UserRepository {
  final Map<String, UserProfile> _profiles = {};

  @override
  Future<UserProfile?> getProfile(String uid) async => _profiles[uid];

  @override
  Future<void> createProfile(UserProfile profile) async {
    _profiles[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {
    final profile = _profiles[uid];
    if (profile != null) _profiles[uid] = profile.copyWith(role: role);
  }
}

void main() {
  late _FakeAuthRepository authRepository;
  late AuthViewModel viewModel;
  late int goToRegisterCount;

  setUp(() {
    authRepository = _FakeAuthRepository();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: _FakeUserRepository(),
      now: () => DateTime(2026, 1, 1, 9),
    );
    goToRegisterCount = 0;
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
  });

  /// Ekranı Türkçe yerelleştirme, tema ve Provider ile sarıp basar.
  Future<void> pumpScreen(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: LoginScreen(onGoToRegister: () => goToRegisterCount++),
        ),
      ),
    );
  }

  /// Sırasıyla e-posta ve şifre alanlarını doldurur.
  Future<void> fillForm(
    WidgetTester tester, {
    required String email,
    required String password,
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
  }

  testWidgets('boş form gönderilince iki alan da hata gösterir ve giriş denenmez',
      (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Bu alan boş bırakılamaz.'), findsNWidgets(2));
    expect(authRepository.signInCalls, isEmpty);
  });

  testWidgets('geçersiz e-posta hata gösterir ve giriş denenmez',
      (tester) async {
    await pumpScreen(tester);

    await fillForm(tester, email: 'ayse-at-ornek', password: 'gizli123');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
    expect(authRepository.signInCalls, isEmpty);
  });

  testWidgets('geçerli form signIn\'i kırpılmış e-posta ve şifreyle çağırır',
      (tester) async {
    await pumpScreen(tester);

    await fillForm(
      tester,
      email: '  ayse@ornek.com ',
      password: 'gizli123',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(authRepository.signInCalls, hasLength(1));
    expect(authRepository.signInCalls.single.email, 'ayse@ornek.com');
    expect(authRepository.signInCalls.single.password, 'gizli123');
  });

  testWidgets('sunucu hatası hata kutusunda gösterilir', (tester) async {
    authRepository.signInFailure =
        const AuthFailure(AuthFailureCode.wrongCredentials);
    await pumpScreen(tester);

    await fillForm(tester, email: 'ayse@ornek.com', password: 'yanlis1');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
  });

  testWidgets('işlem sürerken buton ve kayıt bağlantısı devre dışı kalır',
      (tester) async {
    authRepository.signInGate = Completer<AuthUser>();
    await pumpScreen(tester);

    await fillForm(tester, email: 'ayse@ornek.com', password: 'gizli123');
    await tester.tap(find.byType(FilledButton));
    // İlerleme göstergesi sonsuz animasyon yaptığı için pumpAndSettle yok.
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final link = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Hesabın yok mu? Kayıt ol'),
    );
    expect(button.onPressed, isNull);
    expect(link.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Bekleyen girişi bitir ki test temiz kapansın.
    authRepository.signInGate!
        .complete(const AuthUser(uid: 'uid-1', email: 'ayse@ornek.com'));
    await tester.pumpAndSettle();
  });

  testWidgets('kayıt bağlantısı geri çağrıyı tetikler ve eski hatayı temizler',
      (tester) async {
    authRepository.signInFailure =
        const AuthFailure(AuthFailureCode.wrongCredentials);
    await pumpScreen(tester);

    await fillForm(tester, email: 'ayse@ornek.com', password: 'yanlis1');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(viewModel.failure, AuthFailureCode.wrongCredentials);

    await tester.tap(
      find.widgetWithText(TextButton, 'Hesabın yok mu? Kayıt ol'),
    );
    await tester.pump();

    expect(goToRegisterCount, 1);
    expect(viewModel.failure, isNull);
  });
}