// test/models/schedule_test.dart
//
// Schedule modeli için birim testleri: toMap/fromMap gidiş-dönüşü, saat ve
// gün doğrulamaları, tarih kuralı, copyWith ve eşitlik.
//
// Tarihler yerel saatle kurulur; çünkü Timestamp.toDate() yerel saat
// döndürür ve DateTime eşitliği UTC/yerel farkını da gözetir.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/schedule.dart';

void main() {
  final startDate = DateTime(2026, 10, 8);
  final endDate = DateTime(2026, 11, 8);

  Schedule buildSchedule() => Schedule(
        id: 'sch1',
        medicationId: 'med1',
        times: const ['08:00', '20:00'],
        daysOfWeek: const [1, 2, 3, 4, 5],
        startDate: startDate,
        endDate: endDate,
        doseNote: 'tok karnına',
      );

  Map<String, dynamic> buildMap() => {
        'medicationId': 'med1',
        'times': ['08:00', '20:00'],
        'daysOfWeek': [1, 2, 3, 4, 5],
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'doseNote': 'tok karnına',
      };

  group('toMap', () {
    test('kimliği içermez, tarihi Timestamp, listeleri olduğu gibi yazar', () {
      final map = buildSchedule().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map['startDate'], isA<Timestamp>());
      expect(map['endDate'], isA<Timestamp>());
      expect(map['times'], ['08:00', '20:00']);
      expect(map['daysOfWeek'], [1, 2, 3, 4, 5]);
    });

    test('boş endDate ve doseNote alanlarını yazmaz', () {
      final map = Schedule(
        id: 'sch2',
        medicationId: 'med1',
        times: const ['09:00'],
        daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
        startDate: startDate,
      ).toMap();

      expect(map.containsKey('endDate'), isFalse);
      expect(map.containsKey('doseNote'), isFalse);
    });

    test('toMap sonucu fromMap ile aynı plana döner', () {
      final schedule = buildSchedule();

      expect(Schedule.fromMap('sch1', schedule.toMap()), schedule);
    });
  });

  group('fromMap', () {
    test('isteğe bağlı alanlar yoksa null olur', () {
      final map = buildMap()
        ..remove('endDate')
        ..remove('doseNote');

      final schedule = Schedule.fromMap('sch1', map);

      expect(schedule.endDate, isNull);
      expect(schedule.doseNote, isNull);
    });

    test('bitiş tarihi başlangıçla aynı gün olabilir', () {
      final map = buildMap()..['endDate'] = Timestamp.fromDate(startDate);

      expect(Schedule.fromMap('sch1', map).endDate, startDate);
    });

    test('bitiş tarihi başlangıçtan önceyse FormatException fırlatır', () {
      final map = buildMap()
        ..['endDate'] = Timestamp.fromDate(DateTime(2026, 10, 7));

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('medicationId eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('medicationId');

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('startDate eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('startDate');

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('doseNote metin değilse FormatException fırlatır', () {
      final map = buildMap()..['doseNote'] = 5;

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('times eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('times');

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('times boşsa FormatException fırlatır', () {
      final map = buildMap()..['times'] = <String>[];

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    for (final badTime in ['8:00', '24:00', '08:60', '08-00']) {
      test('geçersiz saat biçimi reddedilir: $badTime', () {
        final map = buildMap()..['times'] = ['08:00', badTime];

        expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
      });
    }

    test('tekrar eden saat FormatException fırlatır', () {
      final map = buildMap()..['times'] = ['08:00', '08:00'];

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('daysOfWeek eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('daysOfWeek');

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('daysOfWeek boşsa FormatException fırlatır', () {
      final map = buildMap()..['daysOfWeek'] = <int>[];

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    for (final badDay in [0, 8]) {
      test('1-7 dışındaki gün reddedilir: $badDay', () {
        final map = buildMap()..['daysOfWeek'] = [1, badDay];

        expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
      });
    }

    test('tekrar eden gün FormatException fırlatır', () {
      final map = buildMap()..['daysOfWeek'] = [1, 1, 2];

      expect(() => Schedule.fromMap('sch1', map), throwsFormatException);
    });

    test('okunan listeler değiştirilemez', () {
      final schedule = Schedule.fromMap('sch1', buildMap());

      expect(() => schedule.times.add('09:00'), throwsUnsupportedError);
      expect(() => schedule.daysOfWeek.add(6), throwsUnsupportedError);
    });
  });

  group('copyWith', () {
    test('yalnızca verilen alanı değiştirir', () {
      final updated = buildSchedule().copyWith(times: const ['07:30']);

      expect(
        updated,
        Schedule(
          id: 'sch1',
          medicationId: 'med1',
          times: const ['07:30'],
          daysOfWeek: const [1, 2, 3, 4, 5],
          startDate: startDate,
          endDate: endDate,
          doseNote: 'tok karnına',
        ),
      );
    });

    test('argümansız çağrı eşit bir kopya üretir', () {
      final schedule = buildSchedule();

      expect(schedule.copyWith(), schedule);
    });
  });

  group('eşitlik', () {
    test('liste içerikleri aynı olan planlar eşittir ve hashCode aynıdır', () {
      expect(buildSchedule(), buildSchedule());
      expect(buildSchedule().hashCode, buildSchedule().hashCode);
    });

    test('saat listesi farklı olan planlar eşit değildir', () {
      final other = buildSchedule().copyWith(times: const ['08:00', '21:00']);

      expect(buildSchedule(), isNot(other));
    });

    test('kimliği farklı olan planlar eşit değildir', () {
      final other = Schedule.fromMap('sch2', buildSchedule().toMap());

      expect(buildSchedule(), isNot(other));
    });
  });
}