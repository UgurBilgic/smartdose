// lib/core/utils/dose_calculator.dart
//
// Doz planlarından bir günün dozlarını üreten saf hesaplayıcı.
//
// Bir plan, bir günde şu koşullarla geçerlidir: gün başlangıç tarihinden
// önce değil, bitiş tarihinden sonra değil (bitiş günü dahil; bitiş yoksa
// süresiz) ve haftanın o günü planın günleri arasında. Geçerli planın her
// saati için bir [DoseSlot] üretilir.
//
// Doz durumu şöyle belirlenir:
//  1. Aynı plan ve aynı doz anı için kayıt varsa kaydın durumu kullanılır
//     (alındı, atlandı, kaçırıldı).
//  2. Kayıt yoksa ve doz anından [missedGrace] kadar süre geçtiyse
//     "kaçırıldı" türetilir.
//  3. Aksi halde doz "bekliyor" sayılır (durum null).
//
// "Bekliyor" ve türetilen "kaçırıldı" Firestore'a yazılmaz. Sınıf, uyum
// istatistiğinde de aynı kurallarla yeniden kullanılır.

import '../../models/dose_log.dart';
import '../../models/enums/dose_status.dart';
import '../../models/schedule.dart';

/// Bir günün tek bir dozu: hangi plan, hangi an ve durumu ne.
final class DoseSlot {
  const DoseSlot({
    required this.scheduleId,
    required this.medicationId,
    required this.scheduledAt,
    required this.status,
    this.doseNote,
  });

  /// Dozun ait olduğu planın kimliği.
  final String scheduleId;

  /// Dozun ait olduğu ilacın kimliği.
  final String medicationId;

  /// Dozun alınması gereken an.
  final DateTime scheduledAt;

  /// Dozun durumu; null ise doz bekliyor.
  final DoseStatus? status;

  /// Planın doz notu; yoksa null.
  final String? doseNote;

  /// Doz henüz sonuçlanmadı mı.
  bool get isPending => status == null;

  @override
  bool operator ==(Object other) =>
      other is DoseSlot &&
      other.scheduleId == scheduleId &&
      other.medicationId == medicationId &&
      other.scheduledAt == scheduledAt &&
      other.status == status &&
      other.doseNote == doseNote;

  @override
  int get hashCode =>
      Object.hash(scheduleId, medicationId, scheduledAt, status, doseNote);
}

/// Doz planlarından günlük doz listesi üreten yardımcı.
abstract final class DoseCalculator {
  /// Dozun "kaçırıldı" sayılması için doz anından sonra beklenen süre.
  static const Duration defaultMissedGrace = Duration(hours: 2);

  /// [day] gününün dozlarını doz anına göre sıralı döndürür.
  ///
  /// [logs], o güne ait (ya da daha geniş bir aralıktaki) doz kayıtlarıdır;
  /// başka günlerin kayıtları sonucu etkilemez. [now] şimdiki andır.
  static List<DoseSlot> slotsForDay({
    required DateTime day,
    required List<Schedule> schedules,
    required List<DoseLog> logs,
    required DateTime now,
    Duration missedGrace = defaultMissedGrace,
  }) {
    final date = _dateOnly(day);

    // Kayıtlar (plan, doz anı) çiftiyle eşlenir; aynı doza birden fazla kayıt
    // varsa sonuncusu geçerlidir.
    final logged = <(String, int), DoseStatus>{};
    for (final log in logs) {
      logged[(log.scheduleId, log.scheduledAt.millisecondsSinceEpoch)] =
          log.status;
    }

    final slots = <DoseSlot>[];
    for (final schedule in schedules) {
      if (!_isActiveOn(schedule, date)) continue;

      for (final time in schedule.times) {
        final scheduledAt = _combine(date, time);
        final key = (schedule.id, scheduledAt.millisecondsSinceEpoch);
        final isOverdue = now.isAfter(scheduledAt.add(missedGrace));

        slots.add(
          DoseSlot(
            scheduleId: schedule.id,
            medicationId: schedule.medicationId,
            scheduledAt: scheduledAt,
            status: logged[key] ?? (isOverdue ? DoseStatus.missed : null),
            doseNote: schedule.doseNote,
          ),
        );
      }
    }

    slots.sort((a, b) {
      final byTime = a.scheduledAt.compareTo(b.scheduledAt);
      return byTime != 0 ? byTime : a.scheduleId.compareTo(b.scheduleId);
    });
    return slots;
  }

  /// Plan [date] gününde geçerli mi (tarih aralığı ve hafta günü).
  static bool _isActiveOn(Schedule schedule, DateTime date) {
    if (date.isBefore(_dateOnly(schedule.startDate))) return false;

    final endDate = schedule.endDate;
    if (endDate != null && date.isAfter(_dateOnly(endDate))) return false;

    return schedule.daysOfWeek.contains(date.weekday);
  }

  /// Saat bilgisini atar: yalnızca yıl, ay, gün.
  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// [date] gününe "HH:mm" saatini ekler.
  static DateTime _combine(DateTime date, String time) {
    final parts = time.split(':');
    return DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }
}