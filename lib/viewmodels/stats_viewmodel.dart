// lib/viewmodels/stats_viewmodel.dart
//
// "İstatistik" ekranının durumunu yöneten ViewModel.
//
// Son [windowDays] günün (bugün dahil) dozlarını DoseCalculator ile, Bugün
// ekranıyla aynı kurallarla hesaplar: plan ve doz kayıtlarından her günün
// dozları üretilir; kayıt yoksa ve tolerans süresi geçmişse doz "kaçırıldı"
// sayılır. Henüz sonuçlanmamış (bekleyen) dozlar uyum yüzdesine katılmaz.
//
// Uyum yüzdesi = alınan / (alınan + atlanan + kaçırılan). Sonuçlanmış doz
// yoksa yüzde null'dır. [refresh] zamanı ve gün değişimini işler;
// [refreshInterval] verilirse ViewModel kendisi düzenli çağırır.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/dose_calculator.dart';
import '../models/dose_log.dart';
import '../models/enums/dose_status.dart';
import '../models/schedule.dart';
import '../repositories/dose_log_repository.dart';
import '../repositories/schedule_repository.dart';

/// İstatistik ekranının durumu.
enum StatsStatus {
  /// İlk veriler bekleniyor.
  loading,

  /// İstatistik hesaplandı.
  ready,

  /// Veriler okunamadı.
  error,
}

/// Tek bir günün doz sayıları.
final class DayStats {
  const DayStats({
    required this.day,
    this.taken = 0,
    this.skipped = 0,
    this.missed = 0,
    this.pending = 0,
  });

  /// Gün (saat bilgisi yok).
  final DateTime day;

  /// Alınan doz sayısı.
  final int taken;

  /// Atlanan doz sayısı.
  final int skipped;

  /// Kaçırılan doz sayısı.
  final int missed;

  /// Henüz sonuçlanmamış doz sayısı.
  final int pending;

  /// Sonuçlanmış (alınan + atlanan + kaçırılan) doz sayısı.
  int get resolved => taken + skipped + missed;

  /// Günün tüm dozları.
  int get total => resolved + pending;
}

/// Son 7 günün uyum istatistiğini hesaplayan ViewModel.
class StatsViewModel extends ChangeNotifier {
  /// İstatistiğin kapsadığı gün sayısı (bugün dahil).
  static const int windowDays = 7;

  /// [now] şimdiki anı üretir; verilmezse sistem saati kullanılır.
  StatsViewModel({
    required this._scheduleRepository,
    required this._doseLogRepository,
    required this._uid,
    DateTime Function()? now,
    Duration? refreshInterval,
  }) : _now = now ?? DateTime.now {
    _start();
    if (refreshInterval != null) {
      _timer = Timer.periodic(refreshInterval, (_) => refresh());
    }
  }

  final ScheduleRepository _scheduleRepository;
  final DoseLogRepository _doseLogRepository;
  final String _uid;
  final DateTime Function() _now;

  StreamSubscription<List<Schedule>>? _scheduleSub;
  StreamSubscription<List<DoseLog>>? _logSub;
  Timer? _timer;

  List<Schedule> _schedules = const [];
  List<DoseLog> _logs = const [];
  bool _hasSchedules = false;
  bool _hasLogs = false;

  late DateTime _today;
  List<DayStats> _days = const [];
  StatsStatus _status = StatsStatus.loading;
  bool _disposed = false;

  /// Ekran durumu.
  StatsStatus get status => _status;

  /// Son 7 günün sayıları, eskiden yeniye (sonuncusu bugün).
  List<DayStats> get days => _days;

  /// Penceredeki alınan doz sayısı.
  int get takenTotal => _days.fold(0, (sum, day) => sum + day.taken);

  /// Penceredeki atlanan doz sayısı.
  int get skippedTotal => _days.fold(0, (sum, day) => sum + day.skipped);

  /// Penceredeki kaçırılan doz sayısı.
  int get missedTotal => _days.fold(0, (sum, day) => sum + day.missed);

  /// Penceredeki sonuçlanmış doz sayısı.
  int get resolvedTotal => takenTotal + skippedTotal + missedTotal;

  /// Uyum yüzdesi (0-100, yuvarlanmış); sonuçlanmış doz yoksa null.
  int? get adherencePercent =>
      resolvedTotal == 0 ? null : (takenTotal * 100 / resolvedTotal).round();

  /// Zamanı yeniden değerlendirir; gün değiştiyse kayıt akışını yeni pencereye
  /// bağlar.
  void refresh() {
    if (_disposed || _status == StatsStatus.error) return;

    final today = _dateOnly(_now());
    if (today != _today) {
      _today = today;
      unawaited(_logSub?.cancel());
      _logs = const [];
      _hasLogs = false;
      _subscribeLogs();
    } else {
      _recompute();
    }
  }

  /// Akışları yeniden dinlemeye başlar (hata sonrası "tekrar dene").
  void retry() {
    if (_disposed) return;

    _cancelSubscriptions();
    _status = StatsStatus.loading;
    _notify();
    _start();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _cancelSubscriptions();
    super.dispose();
  }

  /// Akışları dinlemeye başlar.
  void _start() {
    _today = _dateOnly(_now());
    _hasSchedules = false;
    _hasLogs = false;

    _scheduleSub = _scheduleRepository.watchAll(_uid).listen((list) {
      _schedules = list;
      _hasSchedules = true;
      _recompute();
    }, onError: _onError);

    _subscribeLogs();
  }

  /// Penceredeki doz kayıtlarını dinler.
  void _subscribeLogs() {
    final from =
        DateTime(_today.year, _today.month, _today.day - (windowDays - 1));
    final to = DateTime(_today.year, _today.month, _today.day + 1);

    _logSub = _doseLogRepository.watchRange(_uid, from, to).listen((list) {
      _logs = list;
      _hasLogs = true;
      _recompute();
    }, onError: _onError);
  }

  void _cancelSubscriptions() {
    unawaited(_scheduleSub?.cancel());
    unawaited(_logSub?.cancel());
  }

  void _onError(Object _) {
    _days = const [];
    _status = StatsStatus.error;
    _notify();
  }

  /// İki akış da veri verdiyse günlük sayıları yeniden hesaplar.
  void _recompute() {
    if (!(_hasSchedules && _hasLogs)) return;

    final now = _now();
    final days = <DayStats>[];

    for (var i = 0; i < windowDays; i++) {
      final day = DateTime(
        _today.year,
        _today.month,
        _today.day - (windowDays - 1) + i,
      );
      final slots = DoseCalculator.slotsForDay(
        day: day,
        schedules: _schedules,
        logs: _logs,
        now: now,
      );

      var taken = 0;
      var skipped = 0;
      var missed = 0;
      var pending = 0;
      for (final slot in slots) {
        switch (slot.status) {
          case DoseStatus.taken:
            taken++;
          case DoseStatus.skipped:
            skipped++;
          case DoseStatus.missed:
            missed++;
          case null:
            pending++;
        }
      }
      days.add(
        DayStats(
          day: day,
          taken: taken,
          skipped: skipped,
          missed: missed,
          pending: pending,
        ),
      );
    }

    _days = List.unmodifiable(days);
    _status = StatsStatus.ready;
    _notify();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}