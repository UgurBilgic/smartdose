// lib/core/errors/auth_failure.dart
//
// Kimlik doğrulama sırasında oluşan hataları uygulamanın kendi türüne çevirir.
//
// Hata yalnızca bir kod taşır; kullanıcıya gösterilecek Türkçe metinler ekran
// katmanında .arb dosyasından seçilir. Böylece bu dosyada gömülü metin yoktur.
//
// Firebase hata kodlarını çeviren fabrika saf Dart'tır ve firebase_auth
// paketine bağımlı değildir; Firebase başlatılmadan test edilebilir.
// FirebaseAuthException'ı yakalayıp buraya veren katman AuthService'tir.
//
// Güvenlik: kullanıcı bulunamadı, şifre yanlış ve geçersiz kimlik bilgisi
// hataları tek bir koda indirilir; böylece hangi e-postaların kayıtlı
// olduğu dışarıya sızdırılmaz.

/// Kimlik doğrulama hatasının türü.
enum AuthFailureCode {
  /// E-posta adresinin biçimi geçersiz.
  invalidEmail,

  /// E-posta ya da şifre hatalı (hangisi olduğu bilerek belirtilmez).
  wrongCredentials,

  /// Bu e-posta ile zaten bir hesap var.
  emailAlreadyInUse,

  /// Şifre çok zayıf.
  weakPassword,

  /// Hesap devre dışı bırakılmış.
  userDisabled,

  /// Çok fazla deneme yapıldı; bir süre beklenmeli.
  tooManyRequests,

  /// Ağ bağlantısı yok ya da istek ulaşmadı.
  networkError,

  /// Tanınmayan ya da beklenmeyen hata.
  unknown,
}

/// Kimlik doğrulama işleminin başarısız olduğunu bildiren hata.
class AuthFailure implements Exception {
  const AuthFailure(this.code);

  /// Firebase hata kodunu ([firebaseCode], örneğin "invalid-email")
  /// uygulamanın hata koduna çevirir. Tanınmayan kod [AuthFailureCode.unknown]
  /// olur.
  factory AuthFailure.fromFirebaseCode(String firebaseCode) {
    return AuthFailure(_mapCode(firebaseCode));
  }

  /// Hatanın türü.
  final AuthFailureCode code;

  static AuthFailureCode _mapCode(String firebaseCode) {
    return switch (firebaseCode) {
      'invalid-email' => AuthFailureCode.invalidEmail,
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        AuthFailureCode.wrongCredentials,
      'email-already-in-use' => AuthFailureCode.emailAlreadyInUse,
      'weak-password' => AuthFailureCode.weakPassword,
      'user-disabled' => AuthFailureCode.userDisabled,
      'too-many-requests' => AuthFailureCode.tooManyRequests,
      'network-request-failed' => AuthFailureCode.networkError,
      _ => AuthFailureCode.unknown,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is AuthFailure && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'AuthFailure(${code.name})';
}