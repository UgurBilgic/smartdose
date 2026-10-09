// test/viewmodels/auth_viewmodel_test.dart
//
// AuthViewModel için birim testleri.
//
// Firebase'e bağlı olmayan sahte (fake) repository'ler kullanılır. Sahte
// AuthRepository, Firebase gibi giriş/kayıt/çıkışta kendi oturum olayını da
// yayar; böylece ViewModel'in işlem sırasındaki olayları yok sayması
// sınanır.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/auth_failure.dart';
import 'package:smartdose/models/auth_user.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/user_profile.dart';
import 'package:smartdose/repositories/auth_repository.dart';
import 'package:smartdose/repositories/user_repository.dart';
import 'package:smartdose/viewmodels/auth_viewmodel.dart';

/// AuthRepository'nin Firebase'siz, kontrol edilebilir taklidi.
class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthUser?> controller =
      StreamController<AuthUser?>.broadcast();

  /// Giriş ya da kayıt başarılı olursa dönecek kullanıcı.
  AuthUser? user;

  /// Doluysa giriş, kayıt ve çıkış bu hatayla başarısız olur.
  AuthFailure? failure;

  String? lastEmail;
  int signOutCalls = 0;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => controller.stream;

  @override
  Future<AuthUser> signUp({required String email, required String password}) {
    return _authenticate(email);
  }

  @override
  Future<AuthUser> signIn({required String email, required String password}) {
    return _authenticate(email);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _throwIfFailing();
    controller.add(null);
  }

  Future<AuthUser> _authenticate(String email) async {
    lastEmail = email;
    _throwIfFailing();

    final signedIn = user!;
    // Firebase gibi, başarılı işlemden sonra oturum olayı yayar.
    controller.add(signedIn);
    return signedIn;
  }

  void _throwIfFailing() {
    final error = failure;
    if (error != null) throw error;
  }
}

/// UserRepository'nin bellekte çalışan, kontrol edilebilir taklidi.
class _FakeUserRepository implements UserRepository {
  final Map<String, UserProfile> store = {};
  final List<UserProfile> created = [];
  final List<(String, UserRole)> roleUpdates = [];

  /// Doluysa ilgili işlem bu nesneyi fırlatarak başarısız olur.
  Object? getError;
  Object? createError;
  Object? roleError;

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final error = getError;
    if (error != null) throw error;
    return store[uid];
  }

  @override
  Future<void> createProfile(UserProfile profile) async {
    final error = createError;
    if (error != null) throw error;
    created.add(profile);
    store[profile.id] = profile;
  }

  @override
  Future<void> updateRole(String uid, UserRole role) async {
    final error = roleError;
    if (error != null) throw error;
    roleUpdates.add((uid, role));
    final current = store[uid];
    if (current != null) store[uid] = current.copyWith(role: role);
  }
}

void main() {
  final fixedNow = DateTime(2026, 10, 9, 12);
  const user = AuthUser(uid: 'uid1', email: 'ayse@example.com');

  UserProfile profile({UserRole? role}) => UserProfile(
        id: 'uid1',
        displayName: 'Ayşe',
        email: 'ayse@example.com',
        role: role,
        createdAt: fixedNow,
      );

  late _FakeAuthRepository auth;
  late _FakeUserRepository users;
  late AuthViewModel viewModel;

  /// Sahte oturum olayı yayar ve ViewModel'in işlemesini bekler.
  Future<void> emit(AuthUser? value) async {
    auth.controller.add(value);
    await pumpEventQueue();
  }

  setUp(() {
    auth = _FakeAuthRepository();
    users = _FakeUserRepository();
    viewModel = AuthViewModel(
      authRepository: auth,
      userRepository: users,
      now: () => fixedNow,
    );
  });

  tearDown(() {
    viewModel.dispose();
    // Broadcast controller'ın close() sonucu beklenmez.
    unawaited(auth.controller.close());
  });

  group('başlangıç', () {
    test('ilk olay gelene kadar initializing olur', () {
      expect(viewModel.status, AuthStatus.initializing);
    });

    test('ilk olay null ise signedOut olur', () async {
      await emit(null);

      expect(viewModel.status, AuthStatus.signedOut);
      expect(viewModel.user, isNull);
    });

    test('rolü olan profil varsa ready olur', () async {
      users.store['uid1'] = profile(role: UserRole.patient);

      await emit(user);

      expect(viewModel.status, AuthStatus.ready);
      expect(viewModel.user, user);
      expect(viewModel.profile?.role, UserRole.patient);
    });

    test('rolü olmayan profil varsa needsRole olur', () async {
      users.store['uid1'] = profile();

      await emit(user);

      expect(viewModel.status, AuthStatus.needsRole);
    });

    test('profil yoksa e-posta önekiyle rolsüz profil oluşturulur', () async {
      await emit(user);

      final created = users.created.single;
      expect(created.id, 'uid1');
      expect(created.displayName, 'ayse');
      expect(created.role, isNull);
      expect(created.createdAt, fixedNow);
      expect(viewModel.status, AuthStatus.needsRole);
    });

    test('profil okunamazsa profileUnavailable olur, tekrar dene düzeltir',
        () async {
      users.getError = Exception('ağ yok');
      await emit(user);

      expect(viewModel.status, AuthStatus.profileUnavailable);

      users
        ..getError = null
        ..store['uid1'] = profile(role: UserRole.patient);
      await viewModel.retryLoadProfile();

      expect(viewModel.status, AuthStatus.ready);
    });

    test('oturum dışarıdan kapanırsa signedOut olur', () async {
      users.store['uid1'] = profile(role: UserRole.patient);
      await emit(user);

      await emit(null);

      expect(viewModel.status, AuthStatus.signedOut);
      expect(viewModel.profile, isNull);
    });
  });

  group('signIn', () {
    test('başarılı girişte profil yüklenir ve ready olur', () async {
      users.store['uid1'] = profile(role: UserRole.patient);
      auth.user = user;

      await viewModel.signIn(email: 'ayse@example.com', password: '123456');

      expect(viewModel.status, AuthStatus.ready);
      expect(viewModel.failure, isNull);
      expect(viewModel.isBusy, isFalse);
    });

    test('e-posta kırpılarak repository\'ye iletilir', () async {
      users.store['uid1'] = profile(role: UserRole.patient);
      auth.user = user;

      await viewModel.signIn(email: '  ayse@example.com ', password: '123456');

      expect(auth.lastEmail, 'ayse@example.com');
    });

    test('AuthFailure hata koduna çevrilir ve oturum açılmaz', () async {
      await emit(null);
      auth.failure = const AuthFailure(AuthFailureCode.wrongCredentials);

      await viewModel.signIn(email: 'ayse@example.com', password: 'yanlis');

      expect(viewModel.failure, AuthFailureCode.wrongCredentials);
      expect(viewModel.status, AuthStatus.signedOut);
    });

    test('işlem sırasında isBusy true olur, bitince false olur', () async {
      users.store['uid1'] = profile(role: UserRole.patient);
      auth.user = user;
      final busyValues = <bool>[];
      viewModel.addListener(() => busyValues.add(viewModel.isBusy));

      await viewModel.signIn(email: 'ayse@example.com', password: '123456');

      expect(busyValues.first, isTrue);
      expect(busyValues.last, isFalse);
    });

    test('clearFailure hatayı temizler', () async {
      await emit(null);
      auth.failure = const AuthFailure(AuthFailureCode.wrongCredentials);
      await viewModel.signIn(email: 'ayse@example.com', password: 'yanlis');

      viewModel.clearFailure();

      expect(viewModel.failure, isNull);
    });
  });

  group('signUp', () {
    test('rolsüz profil oluşturur ve needsRole olur', () async {
      auth.user = user;

      await viewModel.signUp(
        displayName: '  Ayşe ',
        email: 'ayse@example.com',
        password: '123456',
      );

      final created = users.created.single;
      expect(created.displayName, 'Ayşe');
      expect(created.email, 'ayse@example.com');
      expect(created.role, isNull);
      expect(created.createdAt, fixedNow);
      expect(viewModel.status, AuthStatus.needsRole);
    });

    test('hesap açılamazsa profil oluşturulmaz', () async {
      await emit(null);
      auth.failure = const AuthFailure(AuthFailureCode.emailAlreadyInUse);

      await viewModel.signUp(
        displayName: 'Ayşe',
        email: 'ayse@example.com',
        password: '123456',
      );

      expect(viewModel.failure, AuthFailureCode.emailAlreadyInUse);
      expect(users.created, isEmpty);
      expect(viewModel.status, AuthStatus.signedOut);
    });

    test('profil yazılamazsa profileUnavailable olur, tekrar dene adı korur',
        () async {
      auth.user = user;
      users.createError = Exception('ağ yok');

      await viewModel.signUp(
        displayName: 'Ayşe',
        email: 'ayse@example.com',
        password: '123456',
      );

      expect(viewModel.status, AuthStatus.profileUnavailable);
      expect(viewModel.user, user);

      users.createError = null;
      await viewModel.retryLoadProfile();

      expect(users.created.single.displayName, 'Ayşe');
      expect(viewModel.status, AuthStatus.needsRole);
    });

    test('Firebase oturum olayı profili ikinci kez oluşturmaz', () async {
      auth.user = user;

      await viewModel.signUp(
        displayName: 'Ayşe',
        email: 'ayse@example.com',
        password: '123456',
      );
      await pumpEventQueue();

      expect(users.created, hasLength(1));
    });
  });

  group('selectRole', () {
    test('rolü kaydeder ve ready olur', () async {
      users.store['uid1'] = profile();
      await emit(user);

      await viewModel.selectRole(UserRole.caregiver);

      expect(users.roleUpdates.single, ('uid1', UserRole.caregiver));
      expect(viewModel.profile?.role, UserRole.caregiver);
      expect(viewModel.status, AuthStatus.ready);
    });

    test('kayıt başarısız olursa unknown hata verir, rol seçilmemiş kalır',
        () async {
      users.store['uid1'] = profile();
      await emit(user);
      users.roleError = Exception('ağ yok');

      await viewModel.selectRole(UserRole.patient);

      expect(viewModel.failure, AuthFailureCode.unknown);
      expect(viewModel.status, AuthStatus.needsRole);
    });

    test('profil yokken hiçbir şey yapmaz', () async {
      await emit(null);

      await viewModel.selectRole(UserRole.patient);

      expect(users.roleUpdates, isEmpty);
      expect(viewModel.failure, isNull);
    });
  });

  group('signOut', () {
    test('oturumu kapatır ve profili temizler', () async {
      users.store['uid1'] = profile(role: UserRole.patient);
      await emit(user);

      await viewModel.signOut();

      expect(auth.signOutCalls, 1);
      expect(viewModel.status, AuthStatus.signedOut);
      expect(viewModel.profile, isNull);
    });
  });
}