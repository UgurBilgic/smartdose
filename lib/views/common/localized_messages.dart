// lib/views/common/localized_messages.dart
//
// Hata kodlarını (AuthFailureCode, ValidationError) kullanıcıya gösterilecek
// yerelleştirilmiş metne çeviren yardımcı.
//
// Uygulamadaki hata türleri metin taşımaz; metin .arb dosyasından gelir. Bu
// uzantı, ekranların her seferinde aynı switch'i yazmasını önler. Switch
// ifadeleri enum'un tüm değerlerini kapsar: yeni bir değer eklenirse
// derleyici burada hata verir, metin eklemek unutulamaz.

import '../../core/errors/auth_failure.dart';
import '../../core/errors/care_link_failure.dart';
import '../../core/utils/validators.dart';
import '../../l10n/app_localizations.dart';

/// Hata kodlarından yerelleştirilmiş metin üreten [AppLocalizations]
/// uzantısı.
extension LocalizedMessages on AppLocalizations {
  /// Kimlik doğrulama hatasının kullanıcıya gösterilecek metni.
  String messageForAuthFailure(AuthFailureCode code) {
    return switch (code) {
      AuthFailureCode.invalidEmail => authErrorInvalidEmail,
      AuthFailureCode.wrongCredentials => authErrorWrongCredentials,
      AuthFailureCode.emailAlreadyInUse => authErrorEmailInUse,
      AuthFailureCode.weakPassword => authErrorWeakPassword,
      AuthFailureCode.userDisabled => authErrorUserDisabled,
      AuthFailureCode.tooManyRequests => authErrorTooManyRequests,
      AuthFailureCode.networkError => authErrorNetwork,
      AuthFailureCode.unknown => authErrorUnknown,
    };
  }

  /// Davet / bağlantı hatasının kullanıcıya gösterilecek metni.
  String messageForCareLinkFailure(CareLinkFailureCode code) {
    return switch (code) {
      CareLinkFailureCode.invalidCode => linkErrorInvalidCode,
      CareLinkFailureCode.notFound => linkErrorNotFound,
      CareLinkFailureCode.expired => linkErrorExpired,
      CareLinkFailureCode.network => linkErrorNetwork,
      // codeTaken kullanıcıya ulaşmaz (yeni kod denenir); yine de genel metin.
      CareLinkFailureCode.codeTaken ||
      CareLinkFailureCode.unknown =>
        linkErrorUnknown,
    };
  }

  /// Form alanı hatasının kullanıcıya gösterilecek metni.
  String messageForValidation(ValidationError error) {
    return switch (error) {
      ValidationError.required => validationRequired,
      ValidationError.invalidEmail => validationInvalidEmail,
      ValidationError.passwordTooShort =>
        validationPasswordTooShort(Validators.minPasswordLength),
      ValidationError.passwordMismatch => validationPasswordMismatch,
    };
  }
}