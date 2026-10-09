// test/models/auth_user_test.dart
//
// AuthUser için birim testleri: eşitlik ve hashCode.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/auth_user.dart';

void main() {
  group('eşitlik', () {
    test('uid ve e-postası aynı olan kullanıcılar eşittir', () {
      const a = AuthUser(uid: 'uid1', email: 'test@example.com');
      const b = AuthUser(uid: 'uid1', email: 'test@example.com');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('uid farklıysa eşit değildir', () {
      const a = AuthUser(uid: 'uid1', email: 'test@example.com');
      const b = AuthUser(uid: 'uid2', email: 'test@example.com');

      expect(a, isNot(b));
    });

    test('e-posta farklıysa ya da boşsa eşit değildir', () {
      const a = AuthUser(uid: 'uid1', email: 'test@example.com');
      const b = AuthUser(uid: 'uid1');

      expect(a, isNot(b));
      expect(b.email, isNull);
    });
  });
}