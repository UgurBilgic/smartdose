// test/views/auth/register_screen_test.dart
//
// RegisterScreen widget testleri: boş form, kısa şifre, uyuşmayan şifre,
// başarılı kayıt, sunucu hatası, meşgul durum ve giriş bağlantısı.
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
import 'package:smartdose/views/auth/register_screen.dart';

/// Elle yazılmış sahte kimlik doğrulama repository'si.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  /// signUp çağrılarının (e-posta, şifre) kaydı.
  final List<({String email, String password})> signUpCalls = [];

  /// Doluysa signUp bu hatayı fırlatır.
  AuthFailure? signUpFailure;

  /// Doluysa signUp bu completer tamamlanana kadar bekler.
  Completer<AuthUser>? signUpGate;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) async {
    signUpCalls.add((email: email, password: password));
    final failure = signUpFailure;
    if (failure != null) throw failure;
    final gate = signUpGate;
    if (gate != null) return gate.future;
    return AuthUser(uid: 'uid-1', email: email);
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

  /// Dinleyicisi olmayan controller'ın close() sonucu beklenmez (aksi halde
  /// tearDown zaman aşımına uğrar).
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Elle yazılmış sahte kullanıcı profili repository'si.
class _FakeUserRepository implements UserRepository {
  /// Yazılan profiller; testler buradan okur.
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
  late _FakeUserRepository userRepository;
  late AuthViewModel viewModel;
  late int goToLoginCount;

  setUp(() {
    authRepository = _FakeAuthRepository();
    userRepository = _FakeUserRepository();
    viewModel = AuthViewModel(
      authRepository: authRepository,
      userRepository: userRepository,
      now: () => DateTime(2026, 1, 1, 9),
    );
    goToLoginCount = 0;
  });

  tearDown(() {
    viewModel.dispose();
    authRepository.dispose();
  });

  /// Ekranı Türkçe yerelleştirme, tema ve Provider ile sarıp basar. Dört
  /// alanın tamamı görünsün diye yüzey yüksekliği büyütülür.
  Future<void> pumpScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<AuthViewModel>.value(
          value: viewModel,
          child: RegisterScreen(onGoToLogin: () => goToLoginCount++),
        ),
      ),
    );
  }

  /// Sırasıyla ad, e-posta, şifre ve şifre tekrarı alanlarını doldurur.
  Future<void> fillForm(
    WidgetTester tester, {
    String name = 'Ayşe Yılmaz',
    String email = 'ayse@ornek.com',
    String password = 'gizli123',
    String? confirm,
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), name);
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    await tester.enterText(fields.at(3), confirm ?? password);
  }

  testWidgets('boş form gönderilince dört alan da hata gösterir',
      (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Bu alan boş bırakılamaz.'), findsNWidgets(4));
    expect(authRepository.signUpCalls, isEmpty);
  });

  testWidgets('kısa şifre hata gösterir ve kayıt denenmez', (tester) async {
    await pumpScreen(tester);

    await fillForm(tester, password: 'abc');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Şifre en az 6 karakter olmalı.'), findsOneWidget);
    expect(authRepository.signUpCalls, isEmpty);
  });

  testWidgets('uyuşmayan şifre tekrarı hata gösterir ve kayıt denenmez',
      (tester) async {
    await pumpScreen(tester);

    await fillForm(tester, password: 'gizli123', confirm: 'gizli124');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Şifreler uyuşmuyor.'), findsOneWidget);
    expect(authRepository.signUpCalls, isEmpty);
  });

  testWidgets('geçerli form signUp\'ı çağırır ve kırpılmış adla profil yazar',
      (tester) async {
    await pumpScreen(tester);

    await fillForm(
      tester,
      name: '  Ayşe Yılmaz ',
      email: '  ayse@ornek.com ',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(authRepository.signUpCalls, hasLength(1));
    expect(authRepository.signUpCalls.single.email, 'ayse@ornek.com');
    expect(authRepository.signUpCalls.single.password, 'gizli123');
    expect(userRepository.profiles['uid-1']?.displayName, 'Ayşe Yılmaz');
    expect(viewModel.status, AuthStatus.needsRole);
  });

  testWidgets('sunucu hatası hata kutusunda gösterilir', (tester) async {
    authRepository.signUpFailure =
        const AuthFailure(AuthFailureCode.emailAlreadyInUse);
    await pumpScreen(tester);

    await fillForm(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Bu e-posta ile zaten bir hesap var.'), findsOneWidget);
  });

  testWidgets('işlem sürerken buton ve giriş bağlantısı devre dışı kalır',
      (tester) async {
    authRepository.signUpGate = Completer<AuthUser>();
    await pumpScreen(tester);

    await fillForm(tester);
    await tester.tap(find.byType(FilledButton));
    // İlerleme göstergesi sonsuz animasyon yaptığı için pumpAndSettle yok.
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final link = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Zaten hesabın var mı? Giriş yap'),
    );
    expect(button.onPressed, isNull);
    expect(link.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Bekleyen kaydı bitir ki test temiz kapansın.
    authRepository.signUpGate!
        .complete(const AuthUser(uid: 'uid-1', email: 'ayse@ornek.com'));
    await tester.pumpAndSettle();
  });

  testWidgets('giriş bağlantısı geri çağrıyı tetikler ve eski hatayı temizler',
      (tester) async {
    authRepository.signUpFailure =
        const AuthFailure(AuthFailureCode.emailAlreadyInUse);
    await pumpScreen(tester);

    await fillForm(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(viewModel.failure, AuthFailureCode.emailAlreadyInUse);

    await tester.tap(
      find.widgetWithText(TextButton, 'Zaten hesabın var mı? Giriş yap'),
    );
    await tester.pump();

    expect(goToLoginCount, 1);
    expect(viewModel.failure, isNull);
  });
}