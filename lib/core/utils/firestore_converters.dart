// lib/core/utils/firestore_converters.dart
//
// Firestore'daki Timestamp alanları ile Dart'taki DateTime değerleri
// arasındaki dönüşümü tek yerde toplar.
//
// Modeller Timestamp türünü hiç görmez; dönüşüm yalnızca toMap/fromMap
// içinde bu sınıf üzerinden yapılır. Zorunlu bir tarih alanı eksikse ya da
// beklenmeyen bir türdeyse sessizce varsayılan değer üretilmez,
// FormatException fırlatılır; böylece bozuk veri fark edilir.

import 'package:cloud_firestore/cloud_firestore.dart';

/// Timestamp <-> DateTime dönüşüm yardımcıları.
abstract final class FirestoreConverters {
  /// [DateTime] değerini Firestore'a yazılacak [Timestamp]'e çevirir.
  static Timestamp toTimestamp(DateTime value) => Timestamp.fromDate(value);

  /// Boş olabilen bir [DateTime] değerini çevirir; boşsa null döner.
  static Timestamp? toTimestampOrNull(DateTime? value) =>
      value == null ? null : Timestamp.fromDate(value);

  /// [map] içindeki zorunlu [field] alanını [DateTime] olarak okur.
  ///
  /// Alan yoksa, null ise ya da Timestamp değilse [FormatException] fırlatır.
  static DateTime requireDateTime(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) {
      throw FormatException('Zorunlu tarih alanı eksik: $field');
    }
    return _parse(value, field);
  }

  /// [map] içindeki isteğe bağlı [field] alanını [DateTime] olarak okur.
  ///
  /// Alan yoksa ya da null ise null döner. Değer varsa ama Timestamp
  /// değilse [FormatException] fırlatır.
  static DateTime? optionalDateTime(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) return null;
    return _parse(value, field);
  }

  /// Değerin Timestamp olduğunu doğrular ve [DateTime]'a çevirir.
  static DateTime _parse(Object value, String field) {
    if (value is Timestamp) return value.toDate();
    throw FormatException(
      'Tarih alanı Timestamp olmalı: $field (gelen tür: ${value.runtimeType})',
    );
  }
}