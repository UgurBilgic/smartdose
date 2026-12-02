// lib/repositories/asset_drug_catalog_repository.dart
//
// DrugCatalogRepository'nin uygulamayla gelen JSON dosyasından okuyan
// uygulaması (assets/data/drug_catalog.json).
//
// Dosya ilk aramada bir kez yüklenir ve bellekte tutulur. Büyük dosya,
// arayüzü dondurmamak için ayrı bir isolate'te (compute) ayrıştırılır.
// Dosya biçimi (tools/build_drug_catalog.py üretir):
//
//   {"source": "...", "updated": "YYYY-MM-DD",
//    "items": {"8699999999999": ["ÜRÜN ADI", "ETKEN MADDE"], ...}}
//
// Etken madde bilinmiyorsa boş metindir. Yükleme başarısız olursa bir
// sonraki aramada yeniden denenir.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/drug_info.dart';
import 'drug_catalog_repository.dart';

/// Katalog JSON'unu barkod -> ilaç haritasına çevirir.
///
/// Beklenen yapı yoksa [FormatException] fırlatır. Isolate'te çalışabilmesi
/// için üst düzey bir fonksiyondur.
Map<String, DrugInfo> parseDrugCatalog(String source) {
  final decoded = jsonDecode(source);
  final items = decoded is Map<String, dynamic> ? decoded['items'] : null;
  if (items is! Map<String, dynamic>) {
    throw const FormatException('Katalogda "items" haritası yok.');
  }

  final result = <String, DrugInfo>{};
  items.forEach((barcode, value) {
    if (value is! List || value.isEmpty || value.first is! String) {
      throw FormatException('Hatalı katalog kaydı: $barcode');
    }
    final ingredient =
        value.length > 1 && value[1] is String ? value[1] as String : '';
    result[barcode] = DrugInfo(
      name: value.first as String,
      activeIngredient: ingredient.trim().isEmpty ? null : ingredient.trim(),
    );
  });
  return result;
}

/// Uygulamayla gelen ilaç kataloğundan arama yapar.
class AssetDrugCatalogRepository implements DrugCatalogRepository {
  /// [bundle] verilmezse uygulamanın varlık paketi kullanılır.
  AssetDrugCatalogRepository({AssetBundle? bundle, String path = defaultPath})
      : _bundle = bundle ?? rootBundle,
        _path = path;

  /// Katalog dosyasının varsayılan yolu.
  static const String defaultPath = 'assets/data/drug_catalog.json';

  /// Bu boyutun üstündeki dosyalar ayrı isolate'te ayrıştırılır.
  static const int _isolateThreshold = 200000;

  final AssetBundle _bundle;
  final String _path;
  Future<Map<String, DrugInfo>>? _items;

  @override
  Future<DrugInfo?> findByGtin(String gtin) async {
    final barcode = DrugCatalogRepository.barcodeFor(gtin);
    if (barcode == null) return null;

    final items = await (_items ??= _load());
    return items[barcode];
  }

  /// Dosyayı okuyup ayrıştırır; hata olursa önbelleği temizler.
  Future<Map<String, DrugInfo>> _load() async {
    try {
      final text = await _bundle.loadString(_path, cache: false);
      return text.length > _isolateThreshold
          ? await compute(parseDrugCatalog, text)
          : parseDrugCatalog(text);
    } catch (_) {
      _items = null;
      rethrow;
    }
  }
}
