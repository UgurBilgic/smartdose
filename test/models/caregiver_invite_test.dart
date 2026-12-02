// test/models/caregiver_invite_test.dart
//
// CaregiverInvite testleri: Firestore dönüşümü, süre dolumu, hatalı veri ve
// eşitlik. Tarihler yerel saatle kurulur (Timestamp.toDate yerel döndürür).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/caregiver_invite.dart';

void main() {
  final createdAt = DateTime(2026, 12, 2, 10);
  final expiresAt = DateTime(2026, 12, 3, 10);
  final invite = CaregiverInvite(
    code: '123456',
    patientUid: 'patient-1',
    patientName: 'Ayşe',
    createdAt: createdAt,
    expiresAt: expiresAt,
  );

  test('toMap kodu içermez, fromMap aynı daveti üretir', () {
    final map = invite.toMap();

    expect(map.containsKey('code'), isFalse);
    expect(map['expiresAt'], isA<Timestamp>());
    expect(CaregiverInvite.fromMap('123456', map), invite);
  });

  test('isExpiredAt bitiş anında ve sonrasında doğrudur', () {
    expect(invite.isExpiredAt(DateTime(2026, 12, 3, 9, 59)), isFalse);
    expect(invite.isExpiredAt(expiresAt), isTrue);
    expect(invite.isExpiredAt(DateTime(2026, 12, 4)), isTrue);
  });

  test('zorunlu alan eksikse FormatException fırlatır', () {
    final map = invite.toMap()..remove('patientUid');

    expect(() => CaregiverInvite.fromMap('123456', map),
        throwsFormatException);
  });

  test('copyWith kodu korur, alanı değiştirir', () {
    final copy = invite.copyWith(patientName: 'Ali');

    expect(copy.code, '123456');
    expect(copy.patientName, 'Ali');
    expect(copy, isNot(invite));
  });
}
