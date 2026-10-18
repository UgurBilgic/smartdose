// lib/repositories/firestore_medication_repository.dart
//
// MedicationRepository'nin Firestore uygulaması
// (users/{uid}/medications/{medicationId}).
//
// Belge ile model arasındaki dönüşümü Medication.fromMap ve toMap yapar; bu
// sınıf yalnızca Firestore çağrılarını yönlendirir. Hatalar olduğu gibi
// iletilir. Çevrimdışıyken yazmalar sunucu onayına kadar tamamlanmaz;
// çevrimdışı davranış Faz 5'te ele alınacaktır.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/medication.dart';
import 'medication_repository.dart';

/// İlaçları Firestore'daki users/{uid}/medications altında tutar.
class FirestoreMedicationRepository implements MedicationRepository {
  /// [firestore] verilmezse varsayılan Firestore örneği kullanılır.
  FirestoreMedicationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _usersCollection = 'users';
  static const String _medicationsCollection = 'medications';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _medications(String uid) =>
      _firestore
          .collection(_usersCollection)
          .doc(uid)
          .collection(_medicationsCollection);

  @override
  String newId(String uid) => _medications(uid).doc().id;

  @override
  Stream<List<Medication>> watchAll(String uid) {
    return _medications(uid).orderBy('expiryDate').snapshots().map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              Medication.fromMap(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<void> save(String uid, Medication medication) {
    return _medications(uid).doc(medication.id).set(medication.toMap());
  }

  @override
  Future<void> delete(String uid, String medicationId) {
    return _medications(uid).doc(medicationId).delete();
  }
}