// test/models/care_link_test.dart
//
// CareLink testleri: Firestore dönüşümü, hatalı veri ve belge kimliği.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/care_link.dart';
import 'package:smartdose/repositories/care_link_repository.dart';

void main() {
  final link = CareLink(
    id: 'patient-1_caregiver-1',
    patientUid: 'patient-1',
    caregiverUid: 'caregiver-1',
    patientName: 'Ayşe',
    inviteCode: '123456',
    createdAt: DateTime(2026, 12, 2, 10),
  );

  test('toMap kimliği içermez, fromMap aynı bağlantıyı üretir', () {
    final map = link.toMap();

    expect(map.containsKey('id'), isFalse);
    expect(map['createdAt'], isA<Timestamp>());
    expect(CareLink.fromMap('patient-1_caregiver-1', map), link);
  });

  test('zorunlu alan eksikse FormatException fırlatır', () {
    final map = link.toMap()..remove('caregiverUid');

    expect(() => CareLink.fromMap('x', map), throwsFormatException);
  });

  test('belge kimliği hasta_bakıcı biçimindedir', () {
    expect(
      CareLinkRepository.idFor('patient-1', 'caregiver-1'),
      'patient-1_caregiver-1',
    );
  });
}
