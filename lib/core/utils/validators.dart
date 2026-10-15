// lib/core/utils/validators.dart
//
// Giriş ve kayıt formlarının alan doğrulamaları.
//
// Fonksiyonlar metin döndürmez; hatanın türünü ValidationError olarak verir.
// Kullanıcıya gösterilecek Türkçe metni ekran, .arb dosyasından seçer.
// Başarı null ile belirtilir (Flutter'ın FormField.validator sözleşmesi).
//
// E-posta denetimi bilerek basittir: yalnızca bariz yazım hatalarını erken
// yakalar. Asıl doğrulamayı Firebase yapar (AuthFailureCode.invalidEmail).
// E-posta ve ad kırpılarak denetlenir; şifre kırpılmaz, boşluk geçerli bir
// karakterdir.

/// Form alanında bulunan hatanın türü.
enum ValidationError {
  /// Alan boş bırakılmış.
  required,

  /// E-posta adresinin biçimi geçersiz.
  invalidEmail,

  /// Şifre en az [Validators.minPasswordLength] karakter olmalı.
  passwordTooShort,

  /// Şifre tekrarı şifreyle uyuşmuyor.
  passwordMismatch,
}

/// Alan doğrulama yardımcıları.
abstract final class Validators {
  /// Şifrenin en az uzunluğu (Firebase'in alt sınırı).
  static const int minPasswordLength = 6;

  /// "bir@alan.uzantı" biçimini arar; boşluk ve ikinci @ içermemelidir.
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Görünen adın boş olmadığını denetler.
  static ValidationError? displayName(String? value) {
    if (value == null || value.trim().isEmpty) return ValidationError.required;
    return null;
  }

  /// E-posta adresinin dolu ve basit biçime uygun olduğunu denetler.
  static ValidationError? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return ValidationError.required;
    if (!_emailPattern.hasMatch(trimmed)) return ValidationError.invalidEmail;
    return null;
  }

  /// Şifrenin dolu ve yeterince uzun olduğunu denetler.
  static ValidationError? password(String? value) {
    if (value == null || value.isEmpty) return ValidationError.required;
    if (value.length < minPasswordLength) {
      return ValidationError.passwordTooShort;
    }
    return null;
  }

  /// Şifre tekrarının dolu olduğunu ve [password] ile aynı olduğunu denetler.
  static ValidationError? confirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) return ValidationError.required;
    if (value != password) return ValidationError.passwordMismatch;
    return null;
  }
}