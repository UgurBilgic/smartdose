// lib/repositories/firestore_care_link_repository.dart
//
// CareLinkRepository'nin Firestore uygulaması.
//
//  - invites/{code}: hastanın davetleri. Kod çakışmasını önlemek için davet
//    bir işlem (transaction) içinde, yalnızca belge yoksa yazılır.
//  - links/{patientUid_caregiverUid}: bağlantılar.
//
// "unavailable" (çevrimdışı/sunucuya ulaşılamadı) hataları
// CareLinkFailure(network) olarak çevrilir. Belge ile model arasındaki
// dönüşümü modellerin fromMap/toMap metotları yapar.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/errors/care_link_failure.dart';
import '../models/care_link.dart';
import '../models/caregiver_invite.dart';
import 'care_link_repository.dart';

/// Davetleri ve bağlantıları Firestore'da tutar.
class FirestoreCareLinkRepository implements CareLinkRepository {
  /// [firestore] verilmezse varsayılan Firestore örneği kullanılır.
  FirestoreCareLinkRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _invitesCollection = 'invites';
  static const String _linksCollection = 'links';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _invites =>
      _firestore.collection(_invitesCollection);

  CollectionReference<Map<String, dynamic>> get _links =>
      _firestore.collection(_linksCollection);

  @override
  Future<void> createInvite(CaregiverInvite invite) {
    return _guard(() async {
      final ref = _invites.doc(invite.code);
      await _firestore.runTransaction<void>((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          throw const CareLinkFailure(CareLinkFailureCode.codeTaken);
        }
        transaction.set(ref, invite.toMap());
      });
    });
  }

  @override
  Future<CaregiverInvite?> getInvite(String code) {
    return _guard(() async {
      final snapshot = await _invites.doc(code).get();
      final data = snapshot.data();
      return data == null ? null : CaregiverInvite.fromMap(code, data);
    });
  }

  @override
  Future<void> saveLink(CareLink link) {
    return _guard(() => _links.doc(link.id).set(link.toMap()));
  }

  @override
  Stream<List<CareLink>> watchForCaregiver(String caregiverUid) {
    return _links
        .where('caregiverUid', isEqualTo: caregiverUid)
        .snapshots()
        .map((snapshot) {
      final links = [
        for (final doc in snapshot.docs) CareLink.fromMap(doc.id, doc.data()),
      ];
      // Sıralama istemcide yapılır; ek bir Firestore dizini gerekmez.
      links.sort((a, b) => a.patientName
          .toLowerCase()
          .compareTo(b.patientName.toLowerCase()));
      return links;
    });
  }

  /// Ağa ulaşılamama hatalarını CareLinkFailure(network)'e çevirir.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable') {
        throw const CareLinkFailure(CareLinkFailureCode.network);
      }
      rethrow;
    }
  }
}
