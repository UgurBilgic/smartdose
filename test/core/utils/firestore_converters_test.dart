// test/core/utils/firestore_converters_test.dart
//
// FirestoreConverters için birim testleri.
//
// Testler saat diliminden bağımsız olsun diye UTC tarihlerle yazıldı ve
// anlar isAtSameMomentAs ile karşılaştırılıyor. Timestamp saf Dart
// sınıfıdır, bu yüzden Firebase başlatılmadan test edilebilir.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/firestore_converters.dart';

void main() {
  final sample = DateTime.utc(2026, 10, 8, 14, 30);

  group('toTimestamp / toTimestampOrNull', () {
    test('DateTime, aynı anı gösteren Timestamp olur ve geri okunabilir', () {
      final timestamp = FirestoreConverters.toTimestamp(sample);
      final result = FirestoreConverters.requireDateTime(
        {'createdAt': timestamp},
        'createdAt',
      );

      expect(result.isAtSameMomentAs(sample), isTrue);
    });

    test('null verilirse null döner', () {
      expect(FirestoreConverters.toTimestampOrNull(null), isNull);
    });

    test('değer verilirse Timestamp döner', () {
      final result = FirestoreConverters.toTimestampOrNull(sample);

      expect(result, isA<Timestamp>());
      expect(result!.toDate().isAtSameMomentAs(sample), isTrue);
    });
  });

  group('requireDateTime', () {
    test('alan eksikse FormatException fırlatır', () {
      expect(
        () => FirestoreConverters.requireDateTime({}, 'createdAt'),
        throwsFormatException,
      );
    });

    test('alan Timestamp değilse FormatException fırlatır', () {
      expect(
        () => FirestoreConverters.requireDateTime(
          {'createdAt': '2026-10-08'},
          'createdAt',
        ),
        throwsFormatException,
      );
    });
  });

  group('optionalDateTime', () {
    test('alan yoksa null döner', () {
      expect(FirestoreConverters.optionalDateTime({}, 'endDate'), isNull);
    });

    test('alan açıkça null ise null döner', () {
      expect(
        FirestoreConverters.optionalDateTime({'endDate': null}, 'endDate'),
        isNull,
      );
    });

    test('geçerli Timestamp varsa DateTime döner', () {
      final result = FirestoreConverters.optionalDateTime(
        {'endDate': Timestamp.fromDate(sample)},
        'endDate',
      );

      expect(result!.isAtSameMomentAs(sample), isTrue);
    });

    test('alan Timestamp değilse FormatException fırlatır', () {
      expect(
        () => FirestoreConverters.optionalDateTime({'endDate': 42}, 'endDate'),
        throwsFormatException,
      );
    });
  });
}