// lib/services/notification_service.dart
//
// Bildirim sisteminin soyut sözleşmesi.
//
// ViewModel ve zamanlayıcı yalnızca bu soyut sınıfı tanır; gerçek uygulama
// flutter_local_notifications'ı kullanır, testlerde elle yazılmış bir fake
// takılır. Bildirim metinleri servis içine gömülmez: ekran, .arb'dan okunan
// metinleri [ReminderTexts] ile verir.

import '../models/reminder.dart';

/// Bildirimde görünen yerelleştirilmiş metinler.
final class ReminderTexts {
  const ReminderTexts({
    required this.channelName,
    required this.channelDescription,
    required this.title,
    required this.bodyFor,
  });

  /// Android bildirim kanalının adı.
  final String channelName;

  /// Android bildirim kanalının açıklaması.
  final String channelDescription;

  /// Bildirim başlığı.
  final String title;

  /// İlaç adından bildirim metnini üretir.
  final String Function(String medicationName) bodyFor;
}

/// Doz hatırlatma bildirimlerini yöneten servis sözleşmesi.
abstract class NotificationService {
  /// Gerekli bildirim izinlerini ister.
  Future<void> requestPermissions();

  /// Önceden planlanmış tüm hatırlatmaları siler ve [reminders] listesini
  /// planlar.
  Future<void> replaceAll(List<Reminder> reminders, ReminderTexts texts);

  /// Planlanmış tüm hatırlatmaları siler.
  Future<void> cancelAll();
}