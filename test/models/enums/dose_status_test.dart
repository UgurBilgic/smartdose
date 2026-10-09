// test/models/enums/dose_status_test.dart
//
// DoseStatus enum'u için birim testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/dose_status.dart';

void main() {
  group('DoseStatus.fromName', () {
    test('her değer kendi adıyla geri çözülür', () {
      for (final status in DoseStatus.values) {
        expect(DoseStatus.fromName(status.name), status);
      }
    });

    test('bilinmeyen değerde FormatException fırlatır', () {
      expect(() => DoseStatus.fromName('unknown'), throwsFormatException);
    });

    test('null değerde FormatException fırlatır', () {
      expect(() => DoseStatus.fromName(null), throwsFormatException);
    });

    test('"pending" saklanan bir durum değildir', () {
      expect(() => DoseStatus.fromName('pending'), throwsFormatException);
    });
  });
}