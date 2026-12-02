// lib/repositories/drug_catalog_repository.dart
//
// GTIN'den ilaç adı ve etken madde bulan katalog sözleşmesi.
//
// ITS karekodundaki GTIN 14 hanelidir ve Türkiye'deki ilaçlarda baştaki "0"
// atılınca kutudaki 13 haneli barkodu (869...) verir. Katalog barkoda göre
// arar; dönüşümü [barcodeFor] yapar.

import '../models/drug_info.dart';

/// Barkod/GTIN ile ilaç bilgisi arama sözleşmesi.
abstract class DrugCatalogRepository {
  /// 14 haneli GTIN'i ("0" ile başlıyorsa) 13 haneli barkoda çevirir; zaten
  /// 13 haneliyse olduğu gibi döner. Başka biçimlerde null döner.
  static String? barcodeFor(String gtin) {
    final digits = gtin.trim();
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    if (digits.length == 13) return digits;
    if (digits.length == 14 && digits.startsWith('0')) {
      return digits.substring(1);
    }
    return null;
  }

  /// [gtin] için katalogdaki ilacı döndürür; bulunamazsa null.
  Future<DrugInfo?> findByGtin(String gtin);
}
