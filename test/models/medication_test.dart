// test/models/medication_test.dart
//
// Medication modeli için birim testleri: toMap/fromMap gidiş-dönüşü,
// hatalı veri durumları, copyWith ve eşitlik.
//
// Tarihler yerel saatle kurulur; çünkü Timestamp.toDate() yerel saat
// döndürür ve DateTime eşitliği UTC/yerel farkını da gözetir.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';

void main() {
  final expiryDate = DateTime(2027, 3, 31);
  final createdAt = DateTime(2026, 10, 8, 14, 30);

  Medication buildMedication() => Medication(
        id: 'med1',
        gtin: '08699504010011',
        name: 'Parol 500 mg',
        activeIngredient: 'Parasetamol',
        serialNumber: 'SN123456',
        batchNumber: 'B2026A',
        expiryDate: expiryDate,
        addedVia: MedicationSource.scan,
        createdAt: createdAt,
      );

  Map<String, dynamic> buildMap() => {
        'gtin': '08699504010011',
        'name': 'Parol 500 mg',
        'activeIngredient': 'Parasetamol',
        'serialNumber': 'SN123456',
        'batchNumber': 'B2026A',
        'expiryDate': Timestamp.fromDate(expiryDate),
        'addedVia': 'scan',
        'createdAt': Timestamp.fromDate(createdAt),
      };

  group('toMap', () {
    test('kimliği içermez, tarihleri Timestamp, eklenme yolunu ad olarak yazar',
        () {
      final map = buildMedication().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map['expiryDate'], isA<Timestamp>());
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['addedVia'], 'scan');
    });

    test('boş isteğe bağlı alanları yazmaz', () {
      final map = Medication(
        id: 'med2',
        name: 'Elle eklenen ilaç',
        expiryDate: expiryDate,
        addedVia: MedicationSource.manual,
        createdAt: createdAt,
      ).toMap();

      expect(map.containsKey('gtin'), isFalse);
      expect(map.containsKey('activeIngredient'), isFalse);
      expect(map.containsKey('serialNumber'), isFalse);
      expect(map.containsKey('batchNumber'), isFalse);
    });

    test('toMap sonucu fromMap ile aynı ilaca döner', () {
      final medication = buildMedication();

      expect(Medication.fromMap('med1', medication.toMap()), medication);
    });
  });

  group('fromMap', () {
    test('isteğe bağlı alanlar yoksa null olur', () {
      final map = buildMap()
        ..remove('gtin')
        ..remove('activeIngredient')
        ..remove('serialNumber')
        ..remove('batchNumber');

      final medication = Medication.fromMap('med1', map);

      expect(medication.gtin, isNull);
      expect(medication.activeIngredient, isNull);
      expect(medication.serialNumber, isNull);
      expect(medication.batchNumber, isNull);
    });

    test('name eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('name');

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('name boşsa FormatException fırlatır', () {
      final map = buildMap()..['name'] = '';

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('expiryDate eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('expiryDate');

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('addedVia eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('addedVia');

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('tanınmayan addedVia değerinde FormatException fırlatır', () {
      final map = buildMap()..['addedVia'] = 'import';

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('createdAt eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('createdAt');

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });

    test('gtin metin değilse FormatException fırlatır', () {
      final map = buildMap()..['gtin'] = 8699504010011;

      expect(() => Medication.fromMap('med1', map), throwsFormatException);
    });
  });

  group('copyWith', () {
    test('yalnızca verilen alanı değiştirir', () {
      final updated = buildMedication().copyWith(batchNumber: 'B2026B');

      expect(
        updated,
        Medication(
          id: 'med1',
          gtin: '08699504010011',
          name: 'Parol 500 mg',
          activeIngredient: 'Parasetamol',
          serialNumber: 'SN123456',
          batchNumber: 'B2026B',
          expiryDate: expiryDate,
          addedVia: MedicationSource.scan,
          createdAt: createdAt,
        ),
      );
    });

    test('argümansız çağrı eşit bir kopya üretir', () {
      final medication = buildMedication();

      expect(medication.copyWith(), medication);
    });
  });

  group('eşitlik', () {
    test('alanları aynı olan ilaçlar eşittir ve hashCode aynıdır', () {
      expect(buildMedication(), buildMedication());
      expect(buildMedication().hashCode, buildMedication().hashCode);
    });

    test('kimliği farklı olan ilaçlar eşit değildir', () {
      final other = Medication.fromMap('med2', buildMedication().toMap());

      expect(buildMedication(), isNot(other));
    });

    test('isteğe bağlı bir alanı farklı olan ilaçlar eşit değildir', () {
      final other = buildMedication().copyWith(serialNumber: 'SN999999');

      expect(buildMedication(), isNot(other));
    });
  });
}