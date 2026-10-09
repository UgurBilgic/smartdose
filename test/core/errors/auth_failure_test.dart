// test/core/errors/auth_failure_test.dart
//
// AuthFailure için birim testleri: Firebase hata kodlarının uygulamanın
// kodlarına eşlenmesi ve eşitlik.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/auth_failure.dart';

void main() {
  // Firebase hata kodu -> beklenen uygulama kodu.
  const mappings = <String, AuthFailureCode>{
    'invalid-email': AuthFailureCode.invalidEmail,
    'user-not-found': AuthFailureCode.wrongCredentials,
    'wrong-password': AuthFailureCode.wrongCredentials,
    'invalid-credential': AuthFailureCode.wrongCredentials,
    'email-already-in-use': AuthFailureCode.emailAlreadyInUse,
    'weak-password': AuthFailureCode.weakPassword,
    'user-disabled': AuthFailureCode.userDisabled,
    'too-many-requests': AuthFailureCode.tooManyRequests,
    'network-request-failed': AuthFailureCode.networkError,
  };

  group('fromFirebaseCode', () {
    mappings.forEach((firebaseCode, expected) {
      test('$firebaseCode -> ${expected.name}', () {
        expect(AuthFailure.fromFirebaseCode(firebaseCode).code, expected);
      });
    });

    test('tanınmayan kod unknown olur', () {
      expect(
        AuthFailure.fromFirebaseCode('operation-not-allowed').code,
        AuthFailureCode.unknown,
      );
    });
  });

  group('eşitlik', () {
    test('aynı koda sahip hatalar eşittir ve hashCode aynıdır', () {
      const a = AuthFailure(AuthFailureCode.weakPassword);
      const b = AuthFailure(AuthFailureCode.weakPassword);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('farklı koda sahip hatalar eşit değildir', () {
      const a = AuthFailure(AuthFailureCode.weakPassword);
      const b = AuthFailure(AuthFailureCode.invalidEmail);

      expect(a, isNot(b));
    });
  });
}