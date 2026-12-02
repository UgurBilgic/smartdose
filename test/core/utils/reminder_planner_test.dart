// test/core/utils/reminder_planner_test.dart
//
// ReminderPlanner testleri: pencere, geçmiş ve sonuçlanmış dozların dışlanması,
// gün ve tarih kuralları, bilinmeyen ilaç, kimlik ve sıralama.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/reminder_planner.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/reminder.dart';
import 'package:smartdose/models/schedule.dart';

void main() {
  // 19 Ekim 2026 pazartesi.
  final morning = DateTime(2026, 10, 19, 7);

  Schedule schedule({
    List<String> times = const ['08:00', '20:00'],
    List<int> days = const [1, 2, 3, 4, 5, 6, 7],
    DateTime? end,
  }) {
    return Schedule(
      id: 's1',
      medicationId: 'm1',
      times: times,
      daysOfWeek: days,
      startDate: DateTime(2026, 10, 1),
      endDate: end,
    );
  }

  DoseLog log(DateTime at, DoseStatus status) {
    return DoseLog(
      id: 'log-${at.millisecondsSinceEpoch}',
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: status,
      actedAt: at,
    );
  }

  List<Reminder> plan({
    DateTime? now,
    List<Schedule>? schedules,
    Map<String, String>? names,
    List<DoseLog> logs = const [],
    int? horizonDays,
  }) {
    return ReminderPlanner.plan(
      now: now ?? morning,
      schedules: schedules ?? [schedule()],
      medicationNames: names ?? const {'m1': 'Parol'},
      todayLogs: logs,
      horizonDays: horizonDays ?? ReminderPlanner.defaultHorizonDays,
    );
  }

  test('günlük plan 7 gün için her doza bir hatırlatma üretir', () {
    final reminders = plan();

    expect(reminders, hasLength(14));
    expect(reminders.first.scheduledAt, DateTime(2026, 10, 19, 8));
    expect(reminders.first.medicationName, 'Parol');
    expect(reminders.last.scheduledAt, DateTime(2026, 10, 25, 20));
  });

  test('saati geçmiş bugünkü doz için hatırlatma yok', () {
    final reminders = plan(now: DateTime(2026, 10, 19, 9));

    expect(reminders, hasLength(13));
    expect(reminders.first.scheduledAt, DateTime(2026, 10, 19, 20));
  });

  test('doz anı tam şimdiyse hatırlatma yok', () {
    final reminders = plan(now: DateTime(2026, 10, 19, 8));

    expect(reminders.first.scheduledAt, DateTime(2026, 10, 19, 20));
  });

  test('bugün alınan ya da atlanan doz için hatırlatma yok', () {
    final reminders = plan(
      logs: [
        log(DateTime(2026, 10, 19, 8), DoseStatus.taken),
        log(DateTime(2026, 10, 19, 20), DoseStatus.skipped),
      ],
    );

    expect(reminders, hasLength(12));
    expect(reminders.first.scheduledAt, DateTime(2026, 10, 20, 8));
  });

  test('yalnızca planın günlerine hatırlatma konur', () {
    final reminders = plan(
      schedules: [schedule(times: const ['08:00'], days: const [2])],
    );

    expect(reminders.map((r) => r.scheduledAt), [DateTime(2026, 10, 20, 8)]);
  });

  test('bitiş tarihinden sonrasına hatırlatma konmaz', () {
    final reminders = plan(schedules: [schedule(end: DateTime(2026, 10, 20))]);

    expect(reminders, hasLength(4));
    expect(reminders.last.scheduledAt, DateTime(2026, 10, 20, 20));
  });

  test('ilacı silinmiş planın hatırlatması yok', () {
    expect(plan(names: const {}), isEmpty);
  });

  test('kimlikler benzersiz, liste zamana göre sıralı', () {
    final reminders = plan();

    expect(reminders.map((r) => r.id).toSet(), hasLength(reminders.length));
    expect(reminders.every((r) => r.id >= 0), isTrue);

    final times = reminders.map((r) => r.scheduledAt).toList();
    expect([...times]..sort(), times);
  });

  test('pencere uzunluğu ayarlanabilir', () {
    expect(plan(horizonDays: 1), hasLength(2));
  });

  test('Reminder eşitliği değerlere dayanır', () {
    final at = DateTime(2026, 10, 19, 8);

    expect(
      Reminder(id: 1, scheduledAt: at, medicationName: 'Parol'),
      Reminder(id: 1, scheduledAt: at, medicationName: 'Parol'),
    );
    expect(
      Reminder(id: 1, scheduledAt: at, medicationName: 'Parol'),
      isNot(Reminder(id: 2, scheduledAt: at, medicationName: 'Parol')),
    );
  });
}