// lib/models/caregiver_invite.dart
//
// Hastanın bakıcısı için oluşturduğu davet (Firestore: invites/{code}).
//
// Belge kimliği 6 haneli davet kodudur ([code]); belgenin içine yazılmaz.
// Davet 24 saat geçerlidir. Bakıcı kodu girince davet okunur ve bir
// CareLink oluşturulur. Tarihler modelde DateTime, Firestore'da Timestamp.
// Zorunlu alan eksik ya da hatalıysa FormatException fırlatılır.

import 'package:flutter/foundation.dart';

import '../core/utils/firestore_converters.dart';
import '../core/utils/map_readers.dart';

/// Bir hastanın bakıcı davet kodu.
@immutable
class CaregiverInvite {
  const CaregiverInvite({
    required this.code,
    required this.patientUid,
    required this.patientName,
    required this.createdAt,
    required this.expiresAt,
  });

  /// Davet kodu (belge kimliği).
  final String code;

  /// Daveti oluşturan hastanın kimliği.
  final String patientUid;

  /// Bakıcının listesinde görünecek hasta adı.
  final String patientName;

  /// Davetin oluşturulduğu an.
  final DateTime createdAt;

  /// Davetin geçerliliğinin bittiği an.
  final DateTime expiresAt;

  /// [now] anında davetin süresi dolmuş mu.
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  /// Firestore belge verisinden bir [CaregiverInvite] üretir.
  factory CaregiverInvite.fromMap(String code, Map<String, dynamic> map) {
    return CaregiverInvite(
      code: code,
      patientUid: MapReaders.requireString(map, 'patientUid'),
      patientName: MapReaders.requireString(map, 'patientName'),
      createdAt: FirestoreConverters.requireDateTime(map, 'createdAt'),
      expiresAt: FirestoreConverters.requireDateTime(map, 'expiresAt'),
    );
  }

  /// Firestore'a yazılacak veriyi üretir; [code] dahil edilmez.
  Map<String, dynamic> toMap() {
    return {
      'patientUid': patientUid,
      'patientName': patientName,
      'createdAt': FirestoreConverters.toTimestamp(createdAt),
      'expiresAt': FirestoreConverters.toTimestamp(expiresAt),
    };
  }

  /// Verilen alanları değiştirilmiş bir kopya döndürür ([code] değişmez).
  CaregiverInvite copyWith({
    String? patientUid,
    String? patientName,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return CaregiverInvite(
      code: code,
      patientUid: patientUid ?? this.patientUid,
      patientName: patientName ?? this.patientName,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaregiverInvite &&
          other.code == code &&
          other.patientUid == patientUid &&
          other.patientName == patientName &&
          other.createdAt == createdAt &&
          other.expiresAt == expiresAt;

  @override
  int get hashCode =>
      Object.hash(code, patientUid, patientName, createdAt, expiresAt);
}
