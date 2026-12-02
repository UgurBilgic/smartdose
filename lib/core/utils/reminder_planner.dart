// lib/core/utils/reminder_planner.dart
//
// Doz planlarından, bildirim olarak planlanacak hatırlatmaları üreten saf
// hesaplayıcı.
//
// Bugünden başlayarak [defaultHorizonDays] gün için DoseCalculator ile
// dozlar hesaplanır. Yalnızca hâlâ bekleyen (kaydı olmayan) ve doz anı
// şimdiden sonra olan dozlar hatırlatma olur; böylece bugün alınan ya da
// atlanan, ayrıca saati geçmiş dozlar için bildirim planlanmaz. Doz kaydı
// yalnızca bugün için okunur (ileri günlerin kaydı yoktur). İlacı silinmiş
// planlar atlanır. Sonuç zamana göre sıralıdır.

import '../../models/dose_log.dart';
import '../../models/reminder.dart';
import '../../models/schedule.dart';
import 'dose_calculator.dart';

/// Hatırlatma listesini hesaplayan yardımcı.
abstract final class ReminderPlanner {
  /// Bugün dahil kaç gün ileriye planlanacağı.
  static const int defaultHorizonDays = 7;

  /// [now]'dan itibaren hatırlatmaları döndürür.
  ///
  /// [medicationNames] ilaç kimliğinden ad eşlemesidir; [todayLogs] bugünün doz
  /// kayıtlarıdır.
  static List<Reminder> plan({
    required DateTime now,
    required List<Schedule> schedules,
    required Map<String, String> medicationNames,
    required List<DoseLog> todayLogs,
    int horizonDays = defaultHorizonDays,
  }) {
    final reminders = <Reminder>[];

    for (var i = 0; i < horizonDays; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final slots = DoseCalculator.slotsForDay(
        day: day,
        schedules: schedules,
        logs: todayLogs,
        now: now,
      );

      for (final slot in slots) {
        if (!slot.isPending || !slot.scheduledAt.isAfter(now)) continue;

        final name = medicationNames[slot.medicationId];
        if (name == null) continue;

        reminders.add(
          Reminder(
            id: _idFor(slot.scheduleId, slot.scheduledAt),
            scheduledAt: slot.scheduledAt,
            medicationName: name,
          ),
        );
      }
    }
    return reminders;
  }

  /// Plan ve dakikadan türetilmiş, 31 bitlik pozitif bildirim kimliği.
  static int _idFor(String scheduleId, DateTime scheduledAt) {
    final minute = scheduledAt.millisecondsSinceEpoch ~/ 60000;
    return Object.hash(scheduleId, minute) & 0x7fffffff;
  }
}