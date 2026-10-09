// test/models/user_profile_test.dart
//
// UserProfile modeli için birim testleri: toMap/fromMap gidiş-dönüşü,
// hatalı veri durumları, copyWith ve eşitlik.
//
// Tarih yerel saatle kurulur; çünkü Timestamp.toDate() yerel saat döndürür
// ve DateTime eşitliği UTC/yerel farkını da gözetir.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/user_role.dart';
import 'package:smartdose/models/user_profile.dart';

void main() {
  final createdAt = DateTime(2026, 10, 8, 14, 30);

  UserProfile buildProfile() => UserProfile(
        id: 'uid1',
        displayName: 'Test Kullanıcı',
        email: 'test@example.com',
        role: UserRole.patient,
        fcmToken: 'token-1',
        createdAt: createdAt,
      );

  Map<String, dynamic> buildMap() => {
        'displayName': 'Test Kullanıcı',
        'email': 'test@example.com',
        'role': 'patient',
        'fcmToken': 'token-1',
        'createdAt': Timestamp.fromDate(createdAt),
      };

  group('toMap', () {
    test('kimliği içermez, tarihi Timestamp olarak yazar', () {
      final map = buildProfile().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map['role'], 'patient');
      expect(map['createdAt'], isA<Timestamp>());
    });

    test('boş rol ve fcmToken alanlarını yazmaz', () {
      final map = UserProfile(
        id: 'uid1',
        displayName: 'Test Kullanıcı',
        email: 'test@example.com',
        createdAt: createdAt,
      ).toMap();

      expect(map.containsKey('role'), isFalse);
      expect(map.containsKey('fcmToken'), isFalse);
    });

    test('toMap sonucu fromMap ile aynı profile döner', () {
      final profile = buildProfile();

      expect(UserProfile.fromMap('uid1', profile.toMap()), profile);
    });
  });

  group('fromMap', () {
    test('rol alanı yoksa role null olur', () {
      final map = buildMap()..remove('role');

      expect(UserProfile.fromMap('uid1', map).role, isNull);
    });

    test('fcmToken alanı yoksa null olur', () {
      final map = buildMap()..remove('fcmToken');

      expect(UserProfile.fromMap('uid1', map).fcmToken, isNull);
    });

    test('displayName eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('displayName');

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });

    test('displayName boşsa FormatException fırlatır', () {
      final map = buildMap()..['displayName'] = '';

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });

    test('email eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('email');

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });

    test('tanınmayan rolde FormatException fırlatır', () {
      final map = buildMap()..['role'] = 'admin';

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });

    test('fcmToken metin değilse FormatException fırlatır', () {
      final map = buildMap()..['fcmToken'] = 42;

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });

    test('createdAt eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('createdAt');

      expect(() => UserProfile.fromMap('uid1', map), throwsFormatException);
    });
  });

  group('copyWith', () {
    test('yalnızca verilen alanı değiştirir', () {
      final updated = buildProfile().copyWith(role: UserRole.caregiver);

      expect(
        updated,
        UserProfile(
          id: 'uid1',
          displayName: 'Test Kullanıcı',
          email: 'test@example.com',
          role: UserRole.caregiver,
          fcmToken: 'token-1',
          createdAt: createdAt,
        ),
      );
    });

    test('argümansız çağrı eşit bir kopya üretir', () {
      final profile = buildProfile();

      expect(profile.copyWith(), profile);
    });
  });

  group('eşitlik', () {
    test('alanları aynı olan profiller eşittir ve hashCode aynıdır', () {
      expect(buildProfile(), buildProfile());
      expect(buildProfile().hashCode, buildProfile().hashCode);
    });

    test('kimliği farklı olan profiller eşit değildir', () {
      final other = UserProfile(
        id: 'uid2',
        displayName: 'Test Kullanıcı',
        email: 'test@example.com',
        role: UserRole.patient,
        fcmToken: 'token-1',
        createdAt: createdAt,
      );

      expect(buildProfile(), isNot(other));
    });
  });
}