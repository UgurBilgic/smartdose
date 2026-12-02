// test/helpers/fake_notification_service.dart
//
// Birden çok testin paylaştığı, elle yazılmış sahte bildirim servisi. Yapılan
// çağrıları kaydeder; isteğe bağlı olarak hata fırlatır ya da bekletir.

import 'dart:async';

import 'package:smartdose/models/reminder.dart';
import 'package:smartdose/services/notification_service.dart';

/// Çağrıları kaydeden sahte bildirim servisi.
class FakeNotificationService implements NotificationService {
  /// requestPermissions çağrı sayısı.
  int permissionRequests = 0;

  /// cancelAll çağrı sayısı.
  int cancelCount = 0;

  /// replaceAll'a verilen listeler (çağrı sırasıyla).
  final List<List<Reminder>> replaced = [];

  /// replaceAll'a verilen metinler (çağrı sırasıyla).
  final List<ReminderTexts> textsUsed = [];

  /// Doluysa replaceAll kaydı aldıktan sonra bu hatayı fırlatır.
  Exception? replaceFailure;

  /// Doluysa replaceAll kaydı aldıktan sonra bu completer tamamlanana kadar
  /// bekler.
  Completer<void>? replaceGate;

  @override
  Future<void> requestPermissions() async {
    permissionRequests++;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders, ReminderTexts texts) async {
    replaced.add(reminders);
    textsUsed.add(texts);

    final failure = replaceFailure;
    if (failure != null) throw failure;

    final gate = replaceGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> cancelAll() async {
    cancelCount++;
  }
}