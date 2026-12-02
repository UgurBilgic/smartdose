// lib/repositories/firestore_dose_log_repository.dart
//
// DoseLogRepository'nin Firestore uygulaması (users/{uid}/doseLogs/{logId}).
//
// Aralık sorgusu tek alan (scheduledAt) üzerinde olduğu için ek dizin
// gerektirmez. Belge dönüşümünü DoseLog.fromMap ve toMap yapar. Hatalar
// olduğu gibi iletilir.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_converters.dart';
import '../models/dose_log.dart';
import 'dose_log_repository.dart';

/// Doz kayıtlarını Firestore'daki users/{uid}/doseLogs altında tutar.
class FirestoreDoseLogRepository implements DoseLogRepository {
  /// [firestore] verilmezse varsayılan Firestore örneği kullanılır.
  FirestoreDoseLogRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _usersCollection = 'users';
  static const String _doseLogsCollection = 'doseLogs';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _logs(String uid) => _firestore
      .collection(_usersCollection)
      .doc(uid)
      .collection(_doseLogsCollection);

  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) {
    return _logs(uid)
        .where(
          'scheduledAt',
          isGreaterThanOrEqualTo: FirestoreConverters.toTimestamp(from),
        )
        .where('scheduledAt', isLessThan: FirestoreConverters.toTimestamp(to))
        .orderBy('scheduledAt')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) DoseLog.fromMap(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<void> save(String uid, DoseLog log) {
    return _logs(uid).doc(log.id).set(log.toMap());
  }
}