// lib/core/utils/map_readers.dart
//
// Firestore belge verisinden (Map) güvenli alan okuma yardımcıları.
//
// Modeller aynı doğrulama kodunu tekrar etmesin diye metin ve liste okuma
// kuralları burada toplanır. Zorunlu bir alan eksik ya da beklenmeyen
// türdeyse sessizce varsayılan değer üretilmez, FormatException
// fırlatılır; böylece bozuk veri fark edilir. Tarih alanları için
// FirestoreConverters kullanılır.
//
// Liste okuyucuları yalnızca türü denetler. Listenin boş olup olmayacağı,
// tekrar içerip içermeyeceği gibi alana özgü kurallar ilgili modelin
// işidir.

/// Map içinden metin ve liste alanlarını doğrulayarak okur.
abstract final class MapReaders {
  /// [map] içindeki zorunlu [field] alanını metin olarak okur.
  ///
  /// Alan yoksa, boş metinse ya da String değilse [FormatException]
  /// fırlatır.
  static String requireString(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Zorunlu metin alanı eksik ya da geçersiz: $field');
  }

  /// [map] içindeki isteğe bağlı [field] alanını metin olarak okur.
  ///
  /// Alan yoksa ya da null ise null döner. Değer varsa ama String değilse
  /// [FormatException] fırlatır.
  static String? optionalString(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Metin alanı String olmalı: $field');
  }

  /// [map] içindeki zorunlu [field] alanını metin listesi olarak okur.
  ///
  /// Alan yoksa, liste değilse ya da bir eleman String değilse
  /// [FormatException] fırlatır. Boş liste geçerli kabul edilir.
  static List<String> requireStringList(
    Map<String, dynamic> map,
    String field,
  ) {
    final value = _requireList(map, field);
    if (value.any((element) => element is! String)) {
      throw FormatException('Liste elemanları String olmalı: $field');
    }
    return List<String>.from(value);
  }

  /// [map] içindeki zorunlu [field] alanını tamsayı listesi olarak okur.
  ///
  /// Alan yoksa, liste değilse ya da bir eleman int değilse
  /// [FormatException] fırlatır. Boş liste geçerli kabul edilir.
  static List<int> requireIntList(Map<String, dynamic> map, String field) {
    final value = _requireList(map, field);
    if (value.any((element) => element is! int)) {
      throw FormatException('Liste elemanları int olmalı: $field');
    }
    return List<int>.from(value);
  }

  /// Alanın var olduğunu ve liste olduğunu doğrular.
  static List<dynamic> _requireList(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is List) return value;
    throw FormatException('Zorunlu liste alanı eksik ya da geçersiz: $field');
  }
}