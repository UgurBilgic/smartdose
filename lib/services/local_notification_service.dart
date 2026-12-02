// lib/services/local_notification_service.dart
//
// NotificationService'in flutter_local_notifications uygulaması (Android).
//
// Hatırlatmalar tek seferlik, tam zamanlı alarm olarak planlanır; tam zamanlı
// alarm izni yoksa yaklaşık zamanlı alarma düşülür. Zaman dilimi
// dönüşümüyle uğraşmamak için anlar UTC'ye çevrilerek verilir (aynı anı
// gösterir). Eklenti platform kanalı kullandığı için bu sınıfın birim testi
// yoktur; telefonda denenir.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';
import 'notification_service.dart';

/// Doz hatırlatmalarını cihazın yerel bildirimleriyle gösterir.
class LocalNotificationService implements NotificationService {
  /// [plugin] verilmezse varsayılan eklenti örneği kullanılır.
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'dose_reminders';
  /// Durum çubuğu simgesi: Android yalnızca saydam zemin üzerindeki beyaz
  /// şekli kullanır, bu yüzden renkli uygulama simgesi yerine ayrı bir
  /// beyaz kapsül simgesi verilir (res/drawable-*/ic_notification.png).
  static const String _androidIcon = '@drawable/ic_notification';

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Eklentiyi bir kez başlatır.
  Future<void> _ensureInitialized() {
    return _initialization ??= _plugin
        .initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings(_androidIcon),
          ),
        )
        .then((_) {});
  }

  @override
  Future<void> requestPermissions() async {
    await _ensureInitialized();
    await _android?.requestNotificationsPermission();
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders, ReminderTexts texts) async {
    await _ensureInitialized();
    await _plugin.cancelAll();

    final canExact = await _android?.canScheduleExactNotifications() ?? false;
    final mode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        texts.channelName,
        channelDescription: texts.channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: texts.title,
        body: texts.bodyFor(reminder.medicationName),
        scheduledDate: tz.TZDateTime.from(reminder.scheduledAt, tz.UTC),
        notificationDetails: details,
        androidScheduleMode: mode,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }
}