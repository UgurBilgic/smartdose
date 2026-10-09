// lib/repositories/auth_repository.dart
//
// Kimlik doğrulama işlemlerinin soyut sözleşmesi.
//
// ViewModel yalnızca bu soyut sınıfı tanır; gerçek uygulama Firebase'i
// kullanır, testlerde ise sahte (fake) bir uygulama takılır. Böylece
// ViewModel testleri Firebase başlatılmadan çalışır.
//
// İmzalarda yalnızca AuthUser ve AuthFailure türleri geçer; Firebase türleri
// bu katmana sızmaz. Kullanıcı profili (görünen ad, rol) bu sözleşmenin
// dışındadır, UserRepository'nin işidir.

import '../core/errors/auth_failure.dart';
import '../models/auth_user.dart';

/// E-posta/şifre ile kayıt, giriş ve çıkış işlemlerinin sözleşmesi.
abstract class AuthRepository {
  /// Şu an oturum açmış kullanıcı; oturum yoksa null.
  AuthUser? get currentUser;

  /// Oturum açıldığında ve kapatıldığında yeni değer yayar; oturum yoksa null.
  Stream<AuthUser?> get authStateChanges;

  /// Yeni bir hesap oluşturur ve oturumu açar.
  ///
  /// Başarısız olursa [AuthFailure] fırlatır.
  Future<AuthUser> signUp({required String email, required String password});

  /// Mevcut bir hesapla oturum açar.
  ///
  /// Başarısız olursa [AuthFailure] fırlatır.
  Future<AuthUser> signIn({required String email, required String password});

  /// Oturumu kapatır. Başarısız olursa [AuthFailure] fırlatır.
  Future<void> signOut();
}