// lib/services/reminder_scheduler.dart
//
// Doz hatırlatmalarını güncel tutan zamanlayıcı.
//
// Doz planlarını, ilaçları ve bugünün doz kayıtlarını dinler; üçü de veri
// verdikten sonra her değişiklikte ReminderPlanner ile hatırlatmaları
// yeniden hesaplayıp NotificationService'e verir. Böylece plan eklenince,
// ilaç silinince ya da bir doz "alındı" işaretlenince bildirimler kendiliğinden
// güncellenir.
//
// Aynı anda tek bir güncelleme çalışır; çalışırken gelen değişiklikler tek
// bir ek güncellemede birleştirilir (eski ve yeni liste birbirine karışmaz).
// Bildirimler en iyi çabayla planlanır: hata uygulamayı durdurmaz. Gün
// değişince ([refresh]) bugünün kayıt akışı yenilenir ve 7 günlük pencere
// ileri kayar; refreshInterval verilirse bu düzenli çağrılır.

import 'dart:async';

import '../core/utils/reminder_planner.dart';
import '../models/dose_log.dart';
import '../models/medication.dart';
import '../models/schedule.dart';
import '../repositories/dose_log_repository.dart';
import '../repositories/medication_repository.dart';
import '../repositories/schedule_repository.dart';
import 'notification_service.dart';

/// Plan ve kayıt değişikliklerini bildirimlere yansıtan zamanlayıcı.
class ReminderScheduler {
  /// `texts` her güncellemede çağrılır (dil değişirse güncel metin alınır).
  /// `now` verilmezse sistem saati kullanılır.
  ReminderScheduler({
    required this._scheduleRepository,
    required this._medicationRepository,
    required this._doseLogRepository,
    required this._notificationService,
    required this._uid,
    required this._texts,
    DateTime Function()? now,
    this._refreshInterval,
  }) : _now = now ?? DateTime.now;

  final ScheduleRepository _scheduleRepository;
  final MedicationRepository _medicationRepository;
  final DoseLogRepository _doseLogRepository;
  final NotificationService _notificationService;
  final String _uid;
  final ReminderTexts Function() _texts;
  final DateTime Function() _now;
  final Duration? _refreshInterval;

  StreamSubscription<List<Schedule>>? _scheduleSub;
  StreamSubscription<List<Medication>>? _medicationSub;
  StreamSubscription<List<DoseLog>>? _logSub;
  Timer? _timer;

  List<Schedule> _schedules = const [];
  List<Medication> _medications = const [];
  List<DoseLog> _logs = const [];
  bool _hasSchedules = false;
  bool _hasMedications = false;
  bool _hasLogs = false;

  late DateTime _today;
  bool _started = false;
  bool _disposed = false;
  bool _syncing = false;
  bool _dirty = false;

  /// İzinleri ister ve akışları dinlemeye başlar. İkinci çağrı yok sayılır.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _today = _dateOnly(_now());

    unawaited(_requestPermissions());

    _scheduleSub = _scheduleRepository.watchAll(_uid).listen((list) {
      _schedules = list;
      _hasSchedules = true;
      _requestSync();
    }, onError: (Object _) {});

    _medicationSub = _medicationRepository.watchAll(_uid).listen((list) {
      _medications = list;
      _hasMedications = true;
      _requestSync();
    }, onError: (Object _) {});

    _subscribeLogs();

    final interval = _refreshInterval;
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) => refresh());
    }
  }

  /// Gün değiştiyse bugünün kayıt akışını yeniler; yeni kayıtlar gelince
  /// hatırlatmalar yeniden planlanır.
  void refresh() {
    if (!_started || _disposed) return;

    final today = _dateOnly(_now());
    if (today == _today) return;

    _today = today;
    unawaited(_logSub?.cancel());
    _logs = const [];
    _hasLogs = false;
    _subscribeLogs();
  }

  /// Dinlemeyi bırakır. Planlanmış bildirimleri silmez (uygulama kapansa da
  /// hatırlatmalar çalışmaya devam etmeli); silmek için
  /// NotificationService.cancelAll çağrılır.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_scheduleSub?.cancel());
    unawaited(_medicationSub?.cancel());
    unawaited(_logSub?.cancel());
  }

  /// Bugünün doz kayıtlarını dinler.
  void _subscribeLogs() {
    final to = DateTime(_today.year, _today.month, _today.day + 1);

    _logSub = _doseLogRepository.watchRange(_uid, _today, to).listen((list) {
      _logs = list;
      _hasLogs = true;
      _requestSync();
    }, onError: (Object _) {});
  }

  Future<void> _requestPermissions() async {
    try {
      await _notificationService.requestPermissions();
    } catch (_) {
      // İzin istenemezse hatırlatmalar yine planlanır; gösterim sistemin
      // iznine bağlıdır.
    }
  }

  /// Üç akış da veri verdiyse güncelleme ister; çalışan güncelleme varsa
  /// değişikliği not eder.
  void _requestSync() {
    if (_disposed || !(_hasSchedules && _hasMedications && _hasLogs)) return;

    if (_syncing) {
      _dirty = true;
      return;
    }
    unawaited(_sync());
  }

  /// Hatırlatmaları hesaplayıp bildirim sistemine verir; çalışırken gelen
  /// değişiklikler için yeniden döner.
  Future<void> _sync() async {
    _syncing = true;
    try {
      do {
        _dirty = false;
        final reminders = ReminderPlanner.plan(
          now: _now(),
          schedules: _schedules,
          medicationNames: {for (final m in _medications) m.id: m.name},
          todayLogs: _logs,
        );
        await _notificationService.replaceAll(reminders, _texts());
      } while (_dirty && !_disposed);
    } catch (_) {
      // Bildirim planlanamazsa uygulama çalışmaya devam eder; bir sonraki
      // değişiklikte yeniden denenir.
    } finally {
      _syncing = false;
    }
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}