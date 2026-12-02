// lib/core/errors/care_link_failure.dart
//
// Bakıcı daveti ve hasta-bakıcı bağlantısı sırasında oluşan hatalar.
//
// Hata yalnızca bir kod taşır; kullanıcıya gösterilecek metin ekran
// katmanında .arb dosyasından seçilir (LocalizedMessages uzantısı).

/// Davet / bağlantı hatasının türü.
enum CareLinkFailureCode {
  /// Girilen kod 6 rakamdan oluşmuyor.
  invalidCode,

  /// Bu kodla bir davet yok (ya da bakıcı kendi davetini girdi).
  notFound,

  /// Davetin süresi dolmuş.
  expired,

  /// Üretilen kod başka bir davette kullanılıyor (yeniden üretilir).
  codeTaken,

  /// Ağ bağlantısı yok ya da sunucuya ulaşılamadı.
  network,

  /// Tanınmayan ya da beklenmeyen hata.
  unknown,
}

/// Davet ya da bağlantı işleminin başarısız olduğunu bildiren hata.
class CareLinkFailure implements Exception {
  const CareLinkFailure(this.code);

  /// Hatanın türü.
  final CareLinkFailureCode code;

  @override
  String toString() => 'CareLinkFailure($code)';
}
