// lib/models/reminder.dart
//
// Planlanmış bir doz hatırlatmasını temsil eder: hangi ilaç için, ne zaman
// ve hangi bildirim kimliğiyle. Firestore'a yazılmaz; doz planlarından ve doz
// kayıtlarından hesaplanır ve bildirim sistemine verilir.

/// Bir dozun bildirim olarak planlanmış hâli.
final class Reminder {
  const Reminder({
    required this.id,
    required this.scheduledAt,
    required this.medicationName,
  });

  /// Bildirim kimliği (31 bitlik, pozitif).
  final int id;

  /// Bildirimin gösterileceği an (yerel saat).
  final DateTime scheduledAt;

  /// Bildirimde yazacak ilaç adı.
  final String medicationName;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.scheduledAt == scheduledAt &&
      other.medicationName == medicationName;

  @override
  int get hashCode => Object.hash(id, scheduledAt, medicationName);

  @override
  String toString() =>
      'Reminder(id: $id, scheduledAt: $scheduledAt, name: $medicationName)';
}