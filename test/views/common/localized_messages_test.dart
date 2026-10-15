// test/views/common/localized_messages_test.dart
//
// LocalizedMessages uzantısı için birim testleri.
//
// Türkçe yerelleştirme sınıfı doğrudan oluşturulur; widget gerekmez. Her
// hata kodunun doğru metne bağlandığı kesin metinle doğrulanır.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/auth_failure.dart';
import 'package:smartdose/core/utils/validators.dart';
import 'package:smartdose/l10n/app_localizations_tr.dart';
import 'package:smartdose/views/common/localized_messages.dart';

void main() {
  final l10n = AppLocalizationsTr();

  group('messageForAuthFailure', () {
    const expected = <AuthFailureCode, String>{
      AuthFailureCode.invalidEmail: 'E-posta adresi geçersiz.',
      AuthFailureCode.wrongCredentials: 'E-posta veya şifre hatalı.',
      AuthFailureCode.emailAlreadyInUse:
          'Bu e-posta ile zaten bir hesap var.',
      AuthFailureCode.weakPassword:
          'Şifre çok zayıf. Daha uzun ve karmaşık bir şifre dene.',
      AuthFailureCode.userDisabled: 'Bu hesap devre dışı bırakılmış.',
      AuthFailureCode.tooManyRequests:
          'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.',
      AuthFailureCode.networkError:
          'Bağlantı kurulamadı. İnternetini kontrol et.',
      AuthFailureCode.unknown: 'Bir şeyler ters gitti. Lütfen tekrar dene.',
    };

    for (final code in AuthFailureCode.values) {
      test('${code.name} doğru metne çevrilir', () {
        expect(l10n.messageForAuthFailure(code), expected[code]);
      });
    }
  });

  group('messageForValidation', () {
    const expected = <ValidationError, String>{
      ValidationError.required: 'Bu alan boş bırakılamaz.',
      ValidationError.invalidEmail: 'Geçerli bir e-posta adresi gir.',
      ValidationError.passwordTooShort: 'Şifre en az 6 karakter olmalı.',
      ValidationError.passwordMismatch: 'Şifreler uyuşmuyor.',
    };

    for (final error in ValidationError.values) {
      test('${error.name} doğru metne çevrilir', () {
        expect(l10n.messageForValidation(error), expected[error]);
      });
    }
  });
}