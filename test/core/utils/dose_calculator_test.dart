// test/core/utils/dose_calculator_test.dart
//
// DoseCalculator testleri: plan geçerliliği, durum türetme, kayıt eşleme ve
// sıralama.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/dose_calculator.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/schedule.dart';

void main() {
  // 19 Ekim 2026 pazartesidir.
  final monday = DateTime(2026, 10, 19);
  final tuesday = DateTime(2026, 10, 20);

  Schedule schedule({
    String id = 's1',
    List<String> times = const ['08:00', '20:00'],
    List<int> days = const [1, 2, 3, 4, 5, 6, 7],
    DateTime? start,
    DateTime? end,
  }) {
    return Schedule(
      id: id,
      medicationId: 'm1',
      times: times,
      daysOfWeek: days,
      startDate: start ?? DateTime(2026, 10, 1),
      endDate: end,
    );
  }

  DoseLog log(String scheduleId, DateTime at, DoseStatus status) {
    return DoseLog(
      id: 'log-${at.millisecondsSinceEpoch}',
      scheduleId: scheduleId,
      medicationId: 'm1',
      scheduledAt: at,
      status: status,
      actedAt: status == DoseStatus.missed ? null : at,
    );
  }

  List<DoseSlot> slots({
    required DateTime day,
    required List<Schedule> schedules,
    List<DoseLog> logs = const [],
    DateTime? now,
  }) {
    return DoseCalculator.slotsForDay(
      day: day,
      schedules: schedules,
      logs: logs,
      now: now ?? DateTime(2026, 10, 19, 7),
    );
  }

  test('günlük plan, doz anına göre sıralı slot üretir', () {
    final result = slots(
      day: monday,
      schedules: [schedule(times: const ['20:00', '08:00'])],
    );

    expect(result.map((s) => s.scheduledAt), [
      DateTime(2026, 10, 19, 8),
      DateTime(2026, 10, 19, 20),
    ]);
  });

  test('gün planın günleri arasında değilse slot yok', () {
    final plan = schedule(days: const [DateTime.monday]);

    expect(monday.weekday, DateTime.monday);
    expect(slots(day: monday, schedules: [plan]), hasLength(2));
    expect(slots(day: tuesday, schedules: [plan]), isEmpty);
  });

  test('başlangıç gününden önce slot yok, başlangıç gününde var', () {
    final plan = schedule(start: monday);

    expect(slots(day: DateTime(2026, 10, 18), schedules: [plan]), isEmpty);
    expect(slots(day: monday, schedules: [plan]), hasLength(2));
  });

  test('bitiş günü dahildir, sonrasında slot yok', () {
    final plan = schedule(end: monday);

    expect(slots(day: monday, schedules: [plan]), hasLength(2));
    expect(slots(day: tuesday, schedules: [plan]), isEmpty);
  });

  test('bitiş tarihi olmayan plan süresizdir', () {
    final plan = schedule();

    expect(slots(day: DateTime(2030, 1, 1), schedules: [plan]), hasLength(2));
  });

  test('doz saati gelmediyse durum bekliyor (null)', () {
    final result = slots(day: monday, schedules: [schedule()]);

    expect(result.every((s) => s.isPending), isTrue);
  });

  test('tolerans süresi dolana kadar bekliyor, sonra kaçırıldı', () {
    final plan = schedule(times: const ['08:00']);

    final atBoundary = slots(
      day: monday,
      schedules: [plan],
      now: DateTime(2026, 10, 19, 10),
    );
    final afterBoundary = slots(
      day: monday,
      schedules: [plan],
      now: DateTime(2026, 10, 19, 10, 1),
    );

    expect(atBoundary.single.status, isNull);
    expect(afterBoundary.single.status, DoseStatus.missed);
  });

  test('kayıt varsa durumu belirler; kaçırıldı türetmesini ezer', () {
    final result = slots(
      day: monday,
      schedules: [schedule()],
      logs: [
        log('s1', DateTime(2026, 10, 19, 8), DoseStatus.taken),
        log('s1', DateTime(2026, 10, 19, 20), DoseStatus.skipped),
      ],
      now: DateTime(2026, 10, 19, 23),
    );

    expect(result.map((s) => s.status), [DoseStatus.taken, DoseStatus.skipped]);
  });

  test('başka dozun ya da başka planın kaydı etkilemez', () {
    final result = slots(
      day: monday,
      schedules: [schedule()],
      logs: [
        log('s2', DateTime(2026, 10, 19, 8), DoseStatus.taken),
        log('s1', DateTime(2026, 10, 19, 20), DoseStatus.taken),
        log('s1', DateTime(2026, 10, 18, 8), DoseStatus.taken),
      ],
    );

    expect(result.first.status, isNull);
    expect(result.last.status, DoseStatus.taken);
  });

  test('kayıtlı kaçırıldı durumu olduğu gibi korunur', () {
    final result = slots(
      day: monday,
      schedules: [schedule(times: const ['08:00'])],
      logs: [log('s1', DateTime(2026, 10, 19, 8), DoseStatus.missed)],
    );

    expect(result.single.status, DoseStatus.missed);
  });

  test('birden fazla plan zamana göre birlikte sıralanır', () {
    final result = slots(
      day: monday,
      schedules: [
        schedule(id: 's1', times: const ['09:00']),
        schedule(id: 's2', times: const ['08:00', '10:00']),
      ],
    );

    expect(
      result.map((s) => (s.scheduleId, s.scheduledAt.hour)),
      [('s2', 8), ('s1', 9), ('s2', 10)],
    );
  });

  test('plan yoksa slot yok', () {
    expect(slots(day: monday, schedules: const []), isEmpty);
  });

  test('DoseSlot eşitliği değerlere dayanır ve isPending durumu yansıtır', () {
    final at = DateTime(2026, 10, 19, 8);
    final a = DoseSlot(
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: null,
    );
    final b = DoseSlot(
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: null,
    );
    final taken = DoseSlot(
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: DoseStatus.taken,
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.isPending, isTrue);
    expect(taken.isPending, isFalse);
  });
}