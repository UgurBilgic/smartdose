// test/models/enums/medication_source_test.dart
//
// MedicationSource enum'u için birim testleri.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/medication_source.dart';

void main() {
  group('MedicationSource.fromName', () {
    test('her değer kendi adıyla geri çözülür', () {
      for (final source in MedicationSource.values) {
        expect(MedicationSource.fromName(source.name), source);
      }
    });

    test('bilinmeyen değerde FormatException fırlatır', () {
      expect(() => MedicationSource.fromName('import'), throwsFormatException);
    });

    test('null değerde FormatException fırlatır', () {
      expect(() => MedicationSource.fromName(null), throwsFormatException);
    });

    test('büyük/küçük harf farkı tanınmaz', () {
      expect(() => MedicationSource.fromName('Scan'), throwsFormatException);
    });
  });
}