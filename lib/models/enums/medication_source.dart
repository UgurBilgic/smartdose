// lib/models/enums/medication_source.dart
//
// Bir ilacın uygulamaya nasıl eklendiğini belirtir.
//
// Karekod okutularak eklenen ilaçlarda GTIN, seri no, parti no ve SKT
// karekoddan gelir; elle eklenen ilaçlarda bu bilgilerin bir kısmı
// bulunmayabilir. Firestore'daki karşılığı Medication belgesindeki
// addedVia alanıdır.
//
// Firestore'daki değer, enum'un adıdır (scan, manual). Veri bozulmasın
// diye bu adlar sonradan değiştirilmemelidir.

/// İlacın eklenme yolu: karekod taraması ya da elle giriş.
enum MedicationSource {
  /// İlaç kutusundaki ITS karekodu okutularak eklendi.
  scan,

  /// İlaç bilgileri kullanıcı tarafından elle girildi.
  manual;

  /// Firestore'dan okunan [value] metnini [MedicationSource]'a çevirir.
  ///
  /// Değer boşsa ya da tanınmıyorsa [FormatException] fırlatır.
  static MedicationSource fromName(String? value) {
    for (final source in MedicationSource.values) {
      if (source.name == value) return source;
    }
    throw FormatException('Bilinmeyen ilaç ekleme yolu: $value');
  }
}