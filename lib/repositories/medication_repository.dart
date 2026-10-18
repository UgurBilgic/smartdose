// lib/repositories/medication_repository.dart
//
// İlaç kayıtlarının soyut sözleşmesi (Firestore: users/{uid}/medications).
//
// ViewModel yalnızca bu soyut sınıfı tanır; gerçek uygulama Firestore'u
// kullanır, testlerde elle yazılmış bir fake takılır. İmzalarda yalnızca
// Medication türü geçer; Firestore türleri bu katmana sızmaz.
//
// Belge kimliği istemcide üretilir ([newId]); böylece kayıt, sunucu
// yanıtını beklemeden kimliğiyle birlikte oluşturulabilir. Başarısızlıkta
// uygulamalar bir Exception fırlatır.

import '../models/medication.dart';

/// Bir kullanıcının ilaç kutularını okuma, kaydetme ve silme sözleşmesi.
abstract class MedicationRepository {
  /// [uid] kullanıcısı için yeni bir belge kimliği üretir (ağ çağrısı yapmaz).
  String newId(String uid);

  /// [uid] kullanıcısının ilaçlarını son kullanma tarihine göre (en yakın
  /// önce) sıralı olarak izler; liste her değiştiğinde yeniden yayılır.
  Stream<List<Medication>> watchAll(String uid);

  /// İlacı kaydeder; aynı kimlikli kayıt varsa üzerine yazar.
  Future<void> save(String uid, Medication medication);

  /// [medicationId] kimlikli ilacı siler.
  Future<void> delete(String uid, String medicationId);
}