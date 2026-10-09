// lib/services/auth_service.dart
//
// Firebase Authentication'ı saran ince servis katmanı.
//
// Firebase'in User ve FirebaseAuthException türleri bu dosyanın dışına
// çıkmaz: oturumdaki kullanıcı AuthUser'a, hatalar AuthFailure'a çevrilir.
// Böylece repository ve ViewModel katmanları Firebase'e bağımlı olmaz ve
// sahte (fake) sınıflarla test edilebilir.
//
// Bu sınıfın kendi iş mantığı yoktur; yalnızca Firebase çağrıları ve tür
// çevirisi yapar. E-posta biçimi ya da şifre kuralı gibi girdi doğrulamaları
// ViewModel ve form katmanının işidir.

import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors/auth_failure.dart';
import '../models/auth_user.dart';

/// E-posta/şifre ile kayıt, giriş ve çıkış işlemlerini yapan servis.
class AuthService {
  /// [firebaseAuth] verilmezse varsayılan Firebase örneği kullanılır.
  AuthService({FirebaseAuth? firebaseAuth})
      : _auth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Şu an oturum açmış kullanıcı; oturum yoksa null.
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  /// Oturum açıldığında ve kapatıldığında yeni değer yayar; oturum yoksa null.
  Stream<AuthUser?> get authStateChanges =>
      _auth.authStateChanges().map(_toAuthUser);

  /// Yeni bir hesap oluşturur ve oturumu açar.
  ///
  /// Başarısız olursa [AuthFailure] fırlatır.
  Future<AuthUser> signUp({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  /// Mevcut bir hesapla oturum açar.
  ///
  /// Başarısız olursa [AuthFailure] fırlatır.
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  /// Oturumu kapatır. Başarısız olursa [AuthFailure] fırlatır.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure.fromFirebaseCode(error.code);
    }
  }

  /// Kayıt ve giriş için ortak akış: işlemi çalıştırır, sonucu [AuthUser]'a
  /// çevirir ve Firebase hatalarını [AuthFailure]'a dönüştürür.
  Future<AuthUser> _authenticate(
    Future<UserCredential> Function() action,
  ) async {
    try {
      final credential = await action();
      final user = _toAuthUser(credential.user);
      if (user == null) {
        // İşlem başarılı göründü ama kullanıcı dönmedi; beklenmeyen durum.
        throw const AuthFailure(AuthFailureCode.unknown);
      }
      return user;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure.fromFirebaseCode(error.code);
    }
  }

  /// Firebase [User]'ını [AuthUser]'a çevirir; kullanıcı yoksa null döner.
  static AuthUser? _toAuthUser(User? user) {
    if (user == null) return null;
    return AuthUser(uid: user.uid, email: user.email);
  }
}