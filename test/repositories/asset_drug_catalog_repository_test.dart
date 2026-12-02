// test/repositories/asset_drug_catalog_repository_test.dart
//
// İlaç kataloğu testleri: GTIN -> barkod dönüşümü, JSON ayrıştırma ve
// varlık dosyasından arama (bir kez yükleme, hatada yeniden deneme).

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/drug_info.dart';
import 'package:smartdose/repositories/asset_drug_catalog_repository.dart';
import 'package:smartdose/repositories/drug_catalog_repository.dart';

/// Metni bellekten veren sahte varlık paketi.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.text);

  String text;

  /// Doluysa yükleme bu hatayı fırlatır.
  Object? failure;

  int loads = 0;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loads++;
    final error = failure;
    if (error != null) throw error;
    return text;
  }
}

const _catalog = '{"source":"TİTCK","updated":"2026-12-01","items":{'
    '"8690000000012":["PAROL 500 MG 20 TABLET","PARASETAMOL"],'
    '"8690000000029":["DENEME ŞURUP",""]}}';

void main() {
  group('barcodeFor', () {
    test('14 haneli GTIN baştaki sıfır atılarak barkoda çevrilir', () {
      expect(DrugCatalogRepository.barcodeFor('08690000000012'),
          '8690000000012');
      expect(DrugCatalogRepository.barcodeFor('8690000000012'),
          '8690000000012');
    });

    test('başka biçimler null döner', () {
      expect(DrugCatalogRepository.barcodeFor('18690000000012'), isNull);
      expect(DrugCatalogRepository.barcodeFor('12345'), isNull);
      expect(DrugCatalogRepository.barcodeFor('08690A00000012'), isNull);
    });
  });

  group('parseDrugCatalog', () {
    test('kayıtları okur, boş etken maddeyi null yapar', () {
      final items = parseDrugCatalog(_catalog);

      expect(items['8690000000012'],
          const DrugInfo(name: 'PAROL 500 MG 20 TABLET', activeIngredient: 'PARASETAMOL'));
      expect(items['8690000000029'], const DrugInfo(name: 'DENEME ŞURUP'));
    });

    test('hatalı yapı FormatException fırlatır', () {
      expect(() => parseDrugCatalog('{"x":1}'), throwsFormatException);
      expect(() => parseDrugCatalog('{"items":{"1":[3]}}'),
          throwsFormatException);
    });
  });

  group('AssetDrugCatalogRepository', () {
    test('GTIN ile bulur, dosyayı bir kez yükler', () async {
      final bundle = _FakeBundle(_catalog);
      final repository = AssetDrugCatalogRepository(bundle: bundle);

      final found = await repository.findByGtin('08690000000012');
      final missing = await repository.findByGtin('08690000000999');

      expect(found?.name, 'PAROL 500 MG 20 TABLET');
      expect(missing, isNull);
      expect(bundle.loads, 1);
    });

    test('yükleme hatasından sonra yeniden dener', () async {
      final bundle = _FakeBundle(_catalog)..failure = Exception('yok');
      final repository = AssetDrugCatalogRepository(bundle: bundle);

      await expectLater(
          repository.findByGtin('08690000000012'), throwsException);

      bundle.failure = null;
      final found = await repository.findByGtin('08690000000012');

      expect(found?.activeIngredient, 'PARASETAMOL');
      expect(bundle.loads, 2);
    });
  });
}
