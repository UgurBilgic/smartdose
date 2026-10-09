// test/models/dose_log_test.dart
//
// DoseLog modeli için birim testleri: toMap/fromMap gidiş-dönüşü, durum ve
// actedAt kuralı, copyWith ve eşitlik.
//
// Tarihler yerel saatle kurulur; çünkü Timestamp.toDate() yerel saat
// döndürür ve DateTime eşitliği UTC/yerel farkını da gözetir.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';

void main() {
  final scheduledAt = DateTime(2026, 10, 8, 8, 0);
  final actedAt = DateTime(2026, 10, 8, 8, 5);

  DoseLog buildTaken() => DoseLog(
        id: 'log1',
        scheduleId: 'sch1',
        medicationId: 'med1',
        scheduledAt: scheduledAt,
        status: DoseStatus.taken,
        actedAt: actedAt,
      );

  DoseLog buildMissed() => DoseLog(
        id: 'log2',
        scheduleId: 'sch1',
        medicationId: 'med1',
        scheduledAt: scheduledAt,
        status: DoseStatus.missed,
      );

  Map<String, dynamic> buildMap({
    String status = 'taken',
    bool withActedAt = true,
  }) =>
      {
        'scheduleId': 'sch1',
        'medicationId': 'med1',
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'status': status,
        if (withActedAt) 'actedAt': Timestamp.fromDate(actedAt),
      };

  group('toMap', () {
    test('kimliği içermez, tarihi Timestamp, durumu ad olarak yazar', () {
      final map = buildTaken().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map['scheduledAt'], isA<Timestamp>());
      expect(map['actedAt'], isA<Timestamp>());
      expect(map['status'], 'taken');
    });

    test('kaçırılan dozda actedAt alanını yazmaz', () {
      final map = buildMissed().toMap();

      expect(map.containsKey('actedAt'), isFalse);
      expect(map['status'], 'missed');
    });

    test('alınan doz toMap sonrası fromMap ile aynı kayda döner', () {
      final log = buildTaken();

      expect(DoseLog.fromMap('log1', log.toMap()), log);
    });

    test('kaçırılan doz toMap sonrası fromMap ile aynı kayda döner', () {
      final log = buildMissed();

      expect(DoseLog.fromMap('log2', log.toMap()), log);
    });
  });

  group('fromMap', () {
    test('atlanan doz actedAt ile okunur', () {
      final log = DoseLog.fromMap('log1', buildMap(status: 'skipped'));

      expect(log.status, DoseStatus.skipped);
      expect(log.actedAt, actedAt);
    });

    test('kaçırılan doz actedAt olmadan okunur', () {
      final log = DoseLog.fromMap(
        'log2',
        buildMap(status: 'missed', withActedAt: false),
      );

      expect(log.status, DoseStatus.missed);
      expect(log.actedAt, isNull);
    });

    test('alınan dozda actedAt yoksa FormatException fırlatır', () {
      final map = buildMap(status: 'taken', withActedAt: false);

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('atlanan dozda actedAt yoksa FormatException fırlatır', () {
      final map = buildMap(status: 'skipped', withActedAt: false);

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('kaçırılan dozda actedAt varsa FormatException fırlatır', () {
      final map = buildMap(status: 'missed');

      expect(() => DoseLog.fromMap('log2', map), throwsFormatException);
    });

    test('actedAt, scheduledAt\'tan önce olabilir', () {
      final map = buildMap()
        ..['actedAt'] = Timestamp.fromDate(DateTime(2026, 10, 8, 7, 55));

      expect(DoseLog.fromMap('log1', map).actedAt, DateTime(2026, 10, 8, 7, 55));
    });

    test('actedAt Timestamp değilse FormatException fırlatır', () {
      final map = buildMap()..['actedAt'] = '2026-10-08';

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('scheduleId eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('scheduleId');

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('medicationId eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('medicationId');

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('scheduledAt eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('scheduledAt');

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('status eksikse FormatException fırlatır', () {
      final map = buildMap()..remove('status');

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });

    test('tanınmayan durumda (pending dahil) FormatException fırlatır', () {
      final map = buildMap(status: 'pending');

      expect(() => DoseLog.fromMap('log1', map), throwsFormatException);
    });
  });

  group('copyWith', () {
    test('kaçırılan doz, durum ve actedAt verilince alınmış olur', () {
      final updated = buildMissed().copyWith(
        status: DoseStatus.taken,
        actedAt: actedAt,
      );

      expect(
        updated,
        DoseLog(
          id: 'log2',
          scheduleId: 'sch1',
          medicationId: 'med1',
          scheduledAt: scheduledAt,
          status: DoseStatus.taken,
          actedAt: actedAt,
        ),
      );
    });

    test('argümansız çağrı eşit bir kopya üretir', () {
      final log = buildTaken();

      expect(log.copyWith(), log);
    });
  });

  group('eşitlik', () {
    test('alanları aynı olan kayıtlar eşittir ve hashCode aynıdır', () {
      expect(buildTaken(), buildTaken());
      expect(buildTaken().hashCode, buildTaken().hashCode);
    });

    test('durumu farklı olan kayıtlar eşit değildir', () {
      final other = buildTaken().copyWith(status: DoseStatus.skipped);

      expect(buildTaken(), isNot(other));
    });

    test('kimliği farklı olan kayıtlar eşit değildir', () {
      final other = DoseLog.fromMap('log9', buildTaken().toMap());

      expect(buildTaken(), isNot(other));
    });
  });
}