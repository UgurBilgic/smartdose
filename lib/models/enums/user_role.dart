// lib/models/enums/user_role.dart
//
// Kullanıcının uygulamadaki rolünü belirtir.
//
// Uygulama tek bir paket olarak çalışır; kullanıcı girişten sonra rolünü
// seçer ve ekranlar bu role göre değişir. Rol hesapta saklanır.
//
// Firestore'daki değer, enum'un adıdır (patient, caregiver). Veri
// bozulmasın diye bu adlar sonradan değiştirilmemelidir.

/// Kullanıcının rolü: hasta ya da bakıcı.
enum UserRole {
  /// İlaçlarını takip eden kullanıcı.
  patient,

  /// Bir hastanın dozlarını izleyen kullanıcı.
  caregiver;

  /// Firestore'dan okunan [value] metnini [UserRole]'e çevirir.
  ///
  /// Değer boşsa ya da tanınmıyorsa [FormatException] fırlatır.
  static UserRole fromName(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    throw FormatException('Bilinmeyen kullanıcı rolü: $value');
  }
}