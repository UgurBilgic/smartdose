// lib/repositories/dose_log_repository.dart
//
// Doz kayıtlarının soyut sözleşmesi (Firestore: users/{uid}/doseLogs).
//
// Aynı doz için tek kayıt bulunsun diye belge kimliği, planın kimliğinden
// ve doz anından türetilir ([idFor]); aynı doz ikinci kez işaretlenirse
// yeni kayıt açılmaz, mevcut kaydın üzerine yazılır. Başarısızlıkta
// uygulamalar bir Exception fırlatır.

import '../models/dose_log.dart';

/// Bir kullanıcının doz kayıtlarını okuma ve kaydetme sözleşmesi.
abstract class DoseLogRepository {
  /// Bir doz için sabit belge kimliği: `scheduleId_scheduledAtMs`.
  ///
  /// Anın milisaniye değeri kullanıldığı için yerel ve UTC gösterimi aynı
  /// kimliği üretir.
  static String idFor(String scheduleId, DateTime scheduledAt) {
    return '${scheduleId}_${scheduledAt.millisecondsSinceEpoch}';
  }

  /// [uid] kullanıcısının, [from] dahil [to] hariç aralıktaki doz kayıtlarını
  /// (doz anına göre) izler; liste her değiştiğinde yeniden yayılır.
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to);

  /// Doz kaydını kaydeder; aynı kimlikli kayıt varsa üzerine yazar.
  Future<void> save(String uid, DoseLog log);
}