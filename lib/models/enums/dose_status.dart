// lib/models/enums/dose_status.dart
//
// Bir doz kaydının sonucunu belirtir.
//
// Yalnızca Firestore'a yazılan üç durumu içerir. "Bekliyor" durumu
// kayıt altına alınmaz; doz zamanı henüz gelmediğinde ya da kayıt
// oluşmadığında arayüz tarafında türetilir.
//
// Firestore'daki değer, enum'un adıdır (taken, skipped, missed). Veri
// bozulmasın diye bu adlar sonradan değiştirilmemelidir.

/// Bir dozun sonucu: alındı, atlandı ya da kaçırıldı.
enum DoseStatus {
  /// Kullanıcı dozu aldığını işaretledi.
  taken,

  /// Kullanıcı dozu bilerek atladı.
  skipped,

  /// Doz saati geçti ve kullanıcı işlem yapmadı.
  missed;

  /// Firestore'dan okunan [value] metnini [DoseStatus]'a çevirir.
  ///
  /// Değer boşsa ya da tanınmıyorsa [FormatException] fırlatır.
  static DoseStatus fromName(String? value) {
    for (final status in DoseStatus.values) {
      if (status.name == value) return status;
    }
    throw FormatException('Bilinmeyen doz durumu: $value');
  }
}