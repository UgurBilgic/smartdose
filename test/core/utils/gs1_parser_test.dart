// test/core/utils/gs1_parser_test.dart
//
// Gs1Parser testleri: ham ve parantezli biçim, alan sırası, tarih kuralları
// ve hatalı veriler.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/gs1_parser.dart';

void main() {
  // Kontrol hanesi geçerli örnek GTIN.
  const gtin = '08690000000012';
  const gs = '\x1D';

  group('geçerli kodlar', () {
    test('ham biçim: tüm alanlar okunur', () {
      final data = Gs1Parser.parse('01${gtin}17270331' '10AB123$gs' '21SN001');

      expect(data.gtin, gtin);
      expect(data.expiryDate, DateTime(2027, 3, 31));
      expect(data.batchNumber, 'AB123');
      expect(data.serialNumber, 'SN001');
    });

    test('alanlar farklı sırada gelebilir', () {
      final data = Gs1Parser.parse('01${gtin}21SN001${gs}17270331' '10AB123');

      expect(data.serialNumber, 'SN001');
      expect(data.expiryDate, DateTime(2027, 3, 31));
      expect(data.batchNumber, 'AB123');
    });

    test('sembol kimliği öneki atlanır', () {
      final data = Gs1Parser.parse(']d201${gtin}17270331');

      expect(data.gtin, gtin);
      expect(data.expiryDate, DateTime(2027, 3, 31));
    });

    test('parantezli biçim okunur', () {
      final data = Gs1Parser.parse('(01)$gtin(17)270331(10)AB123(21)SN001');

      expect(data.gtin, gtin);
      expect(data.expiryDate, DateTime(2027, 3, 31));
      expect(data.batchNumber, 'AB123');
      expect(data.serialNumber, 'SN001');
    });

    test('gün 00 ise ayın son günü alınır', () {
      expect(
        Gs1Parser.parse('01${gtin}17270200').expiryDate,
        DateTime(2027, 2, 28),
      );
      expect(
        Gs1Parser.parse('01${gtin}17280200').expiryDate,
        DateTime(2028, 2, 29),
      );
    });

    test('yalnızca GTIN varsa diğer alanlar null olur', () {
      final data = Gs1Parser.parse('01$gtin');

      expect(data.gtin, gtin);
      expect(data.expiryDate, isNull);
      expect(data.batchNumber, isNull);
      expect(data.serialNumber, isNull);
    });
  });

  group('hatalı kodlar', () {
    test('GTIN yoksa FormatException', () {
      expect(() => Gs1Parser.parse('17270331'), throwsFormatException);
    });

    test('kontrol hanesi yanlışsa FormatException', () {
      expect(() => Gs1Parser.parse('0108690000000013'), throwsFormatException);
    });

    test('eksik GTIN FormatException', () {
      expect(() => Gs1Parser.parse('010869000000'), throwsFormatException);
    });

    test('desteklenmeyen alan kodu FormatException', () {
      expect(() => Gs1Parser.parse('01${gtin}99ABC'), throwsFormatException);
    });

    test('geçersiz ay FormatException', () {
      expect(() => Gs1Parser.parse('01${gtin}17271301'), throwsFormatException);
    });

    test('olmayan gün (30 Şubat) FormatException', () {
      expect(() => Gs1Parser.parse('01${gtin}17270230'), throwsFormatException);
    });

    test('tekrar eden alan FormatException', () {
      expect(
        () => Gs1Parser.parse('01${gtin}10A${gs}10B'),
        throwsFormatException,
      );
    });

    test('boş metin FormatException', () {
      expect(() => Gs1Parser.parse('   '), throwsFormatException);
    });

    test('20 karakterden uzun alan FormatException', () {
      expect(
        () => Gs1Parser.parse('01${gtin}10${'A' * 21}'),
        throwsFormatException,
      );
    });

    test('parantezli biçimde artık metin FormatException', () {
      expect(() => Gs1Parser.parse('(01)${gtin}xyz'), throwsFormatException);
    });
  });

  test('Gs1Data eşitliği değerlere dayanır', () {
    final a = Gs1Parser.parse('01${gtin}17270331');
    final b = Gs1Parser.parse('(01)$gtin(17)270331');

    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });
}