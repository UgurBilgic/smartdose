// lib/repositories/schedule_repository.dart
//
// Doz planlarının soyut sözleşmesi (Firestore: users/{uid}/schedules).
//
// ViewModel yalnızca bu soyut sınıfı tanır; gerçek uygulama Firestore'u
// kullanır, testlerde elle yazılmış bir fake takılır. Belge kimliği
// istemcide üretilir ([newId]). Başarısızlıkta uygulamalar bir Exception
// fırlatır.

import '../models/schedule.dart';

/// Bir kullanıcının doz planlarını okuma, kaydetme ve silme sözleşmesi.
abstract class ScheduleRepository {
  /// [uid] kullanıcısı için yeni bir belge kimliği üretir (ağ çağrısı yapmaz).
  String newId(String uid);

  /// [uid] kullanıcısının tüm planlarını izler; liste her değiştiğinde
  /// yeniden yayılır.
  Stream<List<Schedule>> watchAll(String uid);

  /// Planı kaydeder; aynı kimlikli kayıt varsa üzerine yazar.
  Future<void> save(String uid, Schedule schedule);

  /// [scheduleId] kimlikli planı siler.
  Future<void> delete(String uid, String scheduleId);

  /// [medicationId] ilacına bağlı tüm planları siler (ilaç silinirken).
  Future<void> deleteForMedication(String uid, String medicationId);
}