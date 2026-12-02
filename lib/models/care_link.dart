// lib/models/care_link.dart
//
// Bir hasta ile bakıcısı arasındaki bağlantı (Firestore: links/{linkId}).
//
// Belge kimliği "patientUid_caregiverUid" biçimindedir
// (CareLinkRepository.idFor); böylece güvenlik kuralları bakıcının bir
// hastaya bağlı olup olmadığını tek bir exists() ile denetler. Kimlik
// belgeye yazılmaz. [inviteCode], kuralların bağlantıyı geçerli bir davete
// dayandırabilmesi için saklanır.

import 'package:flutter/foundation.dart';

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';

/// Hasta-bakıcı bağlantısı.
@immutable
class CareLink {
  const CareLink({
    required this.id,
    required this.patientUid,
    required this.caregiverUid,
    required this.patientName,
    required this.inviteCode,
    required this.createdAt,
  });

  /// Belge kimliği ("patientUid_caregiverUid").
  final String id;

  /// Hastanın kimliği.
  final String patientUid;

  /// Bakıcının kimliği.
  final String caregiverUid;

  /// Bakıcının listesinde görünen hasta adı.
  final String patientName;

  /// Bağlantının dayandığı davet kodu.
  final String inviteCode;

  /// Bağlantının kurulduğu an.
  final DateTime createdAt;

  /// Firestore belge verisinden bir [CareLink] üretir.
  factory CareLink.fromMap(String id, Map<String, dynamic> map) {
    return CareLink(
      id: id,
      patientUid: MapReaders.requireString(map, 'patientUid'),
      caregiverUid: MapReaders.requireString(map, 'caregiverUid'),
      patientName: MapReaders.requireString(map, 'patientName'),
      inviteCode: MapReaders.requireString(map, 'inviteCode'),
      createdAt: FirestoreConverters.requireDateTime(map, 'createdAt'),
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [id] dahil edilmez.
  Map<String, dynamic> toMap() {
    return {
      'patientUid': patientUid,
      'caregiverUid': caregiverUid,
      'patientName': patientName,
      'inviteCode': inviteCode,
      'createdAt': FirestoreConverters.toTimestamp(createdAt),
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür ([id] değişmez).
  CareLink copyWith({
    String? patientUid,
    String? caregiverUid,
    String? patientName,
    String? inviteCode,
    DateTime? createdAt,
  }) {
    return CareLink(
      id: id,
      patientUid: patientUid ?? this.patientUid,
      caregiverUid: caregiverUid ?? this.caregiverUid,
      patientName: patientName ?? this.patientName,
      inviteCode: inviteCode ?? this.inviteCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CareLink &&
          other.id == id &&
          other.patientUid == patientUid &&
          other.caregiverUid == caregiverUid &&
          other.patientName == patientName &&
          other.inviteCode == inviteCode &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
      id, patientUid, caregiverUid, patientName, inviteCode, createdAt);
}
