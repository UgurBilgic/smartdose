// lib/repositories/firestore_schedule_repository.dart
//
// ScheduleRepository'nin Firestore uygulaması
// (users/{uid}/schedules/{scheduleId}).
//
// Belge ile model arasındaki dönüşümü Schedule.fromMap ve toMap yapar; bu
// sınıf yalnızca Firestore çağrılarını yönlendirir. Hatalar olduğu gibi
// iletilir. Çevrimdışı davranış ileride ayrıca ele alınacaktır.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/schedule.dart';
import 'schedule_repository.dart';

/// Doz planlarını Firestore'daki users/{uid}/schedules altında tutar.
class FirestoreScheduleRepository implements ScheduleRepository {
  /// [firestore] verilmezse varsayılan Firestore örneği kullanılır.
  FirestoreScheduleRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _usersCollection = 'users';
  static const String _schedulesCollection = 'schedules';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _schedules(String uid) =>
      _firestore
          .collection(_usersCollection)
          .doc(uid)
          .collection(_schedulesCollection);

  @override
  String newId(String uid) => _schedules(uid).doc().id;

  @override
  Stream<List<Schedule>> watchAll(String uid) {
    return _schedules(uid).snapshots().map(
          (snapshot) => [
            for (final doc in snapshot.docs) Schedule.fromMap(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<void> save(String uid, Schedule schedule) {
    return _schedules(uid).doc(schedule.id).set(schedule.toMap());
  }

  @override
  Future<void> delete(String uid, String scheduleId) {
    return _schedules(uid).doc(scheduleId).delete();
  }

  @override
  Future<void> deleteForMedication(String uid, String medicationId) async {
    final snapshot = await _schedules(uid)
        .where('medicationId', isEqualTo: medicationId)
        .get();

    // Tek seferde, ya hepsi ya hiçbiri silinsin.
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}