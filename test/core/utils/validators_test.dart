// test/core/utils/validators_test.dart
//
// Validators için birim testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/validators.dart';

void main() {
  group('displayName', () {
    test('null ya da yalnızca boşluk ise required döner', () {
      expect(Validators.displayName(null), ValidationError.required);
      expect(Validators.displayName('   '), ValidationError.required);
    });

    test('dolu ad geçerlidir', () {
      expect(Validators.displayName('Ayşe'), isNull);
    });
  });

  group('email', () {
    test('null ya da yalnızca boşluk ise required döner', () {
      expect(Validators.email(null), ValidationError.required);
      expect(Validators.email('  '), ValidationError.required);
    });

    test('@ işareti yoksa invalidEmail döner', () {
      expect(Validators.email('ayse.example.com'), ValidationError.invalidEmail);
    });

    test('alan uzantısı (nokta) yoksa invalidEmail döner', () {
      expect(Validators.email('ayse@example'), ValidationError.invalidEmail);
    });

    test('adres içinde boşluk varsa invalidEmail döner', () {
      expect(
        Validators.email('ay se@example.com'),
        ValidationError.invalidEmail,
      );
    });

    test('geçerli adres null döner', () {
      expect(Validators.email('ayse@example.com'), isNull);
    });

    test('baştaki ve sondaki boşluklar yok sayılır', () {
      expect(Validators.email('  ayse@example.com '), isNull);
    });
  });

  group('password', () {
    test('null ya da boş ise required döner', () {
      expect(Validators.password(null), ValidationError.required);
      expect(Validators.password(''), ValidationError.required);
    });

    test('6 karakterden kısaysa passwordTooShort döner', () {
      expect(Validators.password('12345'), ValidationError.passwordTooShort);
    });

    test('6 karakter ve üzeri geçerlidir', () {
      expect(Validators.password('123456'), isNull);
    });

    test('boşluklar kırpılmaz, karakter sayılır', () {
      expect(Validators.password('      '), isNull);
    });
  });

  group('confirmPassword', () {
    test('null ya da boş ise required döner', () {
      expect(Validators.confirmPassword(null, '123456'), ValidationError.required);
      expect(Validators.confirmPassword('', '123456'), ValidationError.required);
    });

    test('şifreyle uyuşmuyorsa passwordMismatch döner', () {
      expect(
        Validators.confirmPassword('654321', '123456'),
        ValidationError.passwordMismatch,
      );
    });

    test('şifreyle aynıysa null döner', () {
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });
  });
}