// test/models/enums/user_role_test.dart
//
// UserRole enum'u için birim testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/user_role.dart';

void main() {
  group('UserRole.fromName', () {
    test('her değer kendi adıyla geri çözülür', () {
      for (final role in UserRole.values) {
        expect(UserRole.fromName(role.name), role);
      }
    });

    test('bilinmeyen değerde FormatException fırlatır', () {
      expect(() => UserRole.fromName('admin'), throwsFormatException);
    });

    test('null değerde FormatException fırlatır', () {
      expect(() => UserRole.fromName(null), throwsFormatException);
    });

    test('büyük/küçük harf farkı tanınmaz', () {
      expect(() => UserRole.fromName('Patient'), throwsFormatException);
    });
  });
}