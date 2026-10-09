// test/repositories/auth_repository_impl_test.dart
//
// AuthRepositoryImpl için birim testleri.
//
// Firebase'e bağlı olmayan sahte bir AuthService kullanılır. Testler,
// repository'nin argümanları servise aynen ilettiğini ve sonucu ya da
// AuthFailure'ı değiştirmeden geri döndürdüğünü doğrular.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/auth_failure.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/repositories/auth_repository_impl.dart';
import 'package:smartdose/services/auth_service.dart';

/// AuthService'in Firebase'siz, kontrol edilebilir taklidi.
class _FakeAuthService implements AuthService {
  AuthUser? user;
  AuthFailure? failure;
  final StreamController<AuthUser?> controller = StreamController<AuthUser?>();

  String? lastEmail;
  String? lastPassword;
  int signOutCalls = 0;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authStateChanges => controller.stream;

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    lastPassword = password;
    _throwIfFailing();
    return user!;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    lastPassword = password;
    _throwIfFailing();
    return user!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _throwIfFailing();
  }

  void _throwIfFailing() {
    final error = failure;
    if (error != null) throw error;
  }
}

void main() {
  const user = AuthUser(uid: 'uid1', email: 'test@example.com');
  const failure = AuthFailure(AuthFailureCode.wrongCredentials);

  late _FakeAuthService fakeService;
  late AuthRepositoryImpl repository;

  setUp(() {
    fakeService = _FakeAuthService()..user = user;
    repository = AuthRepositoryImpl(fakeService);
  });

    tearDown(() {
    // Dinleyicisi olmayan bir controller'ın close() sonucu tamamlanmaz;
    // bu yüzden beklenmez, yalnızca kapatma başlatılır.
    unawaited(fakeService.controller.close());
  });

  test('currentUser servisin değerini döndürür', () {
    expect(repository.currentUser, user);

    fakeService.user = null;
    expect(repository.currentUser, isNull);
  });

  test('authStateChanges servisin olaylarını iletir', () async {
    final expectation = expectLater(
      repository.authStateChanges,
      emitsInOrder([user, null]),
    );

    fakeService.controller
      ..add(user)
      ..add(null);

    await expectation;
  });

  test('signUp bilgileri servise iletir ve kullanıcıyı döndürür', () async {
    final result = await repository.signUp(
      email: 'yeni@example.com',
      password: 'sifre123',
    );

    expect(result, user);
    expect(fakeService.lastEmail, 'yeni@example.com');
    expect(fakeService.lastPassword, 'sifre123');
  });

  test('signIn bilgileri servise iletir ve kullanıcıyı döndürür', () async {
    final result = await repository.signIn(
      email: 'test@example.com',
      password: 'sifre123',
    );

    expect(result, user);
    expect(fakeService.lastEmail, 'test@example.com');
    expect(fakeService.lastPassword, 'sifre123');
  });

  test('signUp servisin AuthFailure hatasını değiştirmeden iletir', () {
    fakeService.failure = failure;

    expect(
      repository.signUp(email: 'a@b.com', password: '123456'),
      throwsA(failure),
    );
  });

  test('signIn servisin AuthFailure hatasını değiştirmeden iletir', () {
    fakeService.failure = failure;

    expect(
      repository.signIn(email: 'a@b.com', password: '123456'),
      throwsA(failure),
    );
  });

  test('signOut servisi bir kez çağırır', () async {
    await repository.signOut();

    expect(fakeService.signOutCalls, 1);
  });

  test('signOut servisin AuthFailure hatasını değiştirmeden iletir', () {
    fakeService.failure = failure;

    expect(repository.signOut(), throwsA(failure));
  });
}