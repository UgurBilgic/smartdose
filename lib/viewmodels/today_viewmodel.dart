// lib/viewmodels/today_viewmodel.dart
//
// "Bugün" ekranının durumunu yöneten ViewModel.
//
// Üç akışı birlikte dinler: doz planları, bugünün doz kayıtları ve ilaçlar
// (ilaç adları için). Üçü de en az bir kez veri verene kadar durum
// [TodayStatus.loading] kalır. Dozlar DoseCalculator ile hesaplanır; planı
// bulunan ama ilacı silinmiş dozlar gösterilmez.
//
// Zaman geçtikçe "bekliyor" bir doz "kaçırıldı" olur ve gece yarısı gün
// değişir; bunun için [refresh] çağrılır. [refreshInterval] verilirse
// ViewModel kendisi düzenli olarak çağırır, verilmezse (testler) yalnızca
// elle çağrılır.
//
// "Aldım" ve "Atla" işlemleri doz kaydını yazar. Kayıt kimliği doza özgü
// olduğu için aynı dozun tekrar işaretlenmesi yeni kayıt açmaz. Sonuçlanmış
// (alındı/atlandı) bir doz tekrar işaretlenmez; kaçırılmış bir doz sonradan
// "aldım" ya da "atla" olarak işaretlenebilir. Sonuç, kayıt akışından gelir.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/dose_calculator.dart';
import '../models/dose_log.dart';
import '../models/enums/dose_status.dart';
import '../models/medication.dart';
import '../models/schedule.dart';
import '../repositories/dose_log_repository.dart';
import '../repositories/medication_repository.dart';
import '../repositories/schedule_repository.dart';

/// Bugün ekranının durumu.
enum TodayStatus {
  /// İlk veriler bekleniyor.
  loading,

  /// Dozlar hesaplandı (liste boş olabilir).
  ready,

  /// Veriler okunamadı.
  error,
}

/// Bir doz ve ait olduğu ilacın adı.
final class TodayDose {
  const TodayDose({required this.slot, required this.medicationName});

  /// Dozun kendisi.
  final DoseSlot slot;

  /// İlacın adı.
  final String medicationName;
}

/// Günün dozlarını gösteren ve "aldım / atla" kaydını yazan ViewModel.
class TodayViewModel extends ChangeNotifier {
  /// [now] şimdiki anı üretir; verilmezse sistem saati kullanılır.
  TodayViewModel({
    required this._scheduleRepository,
    required this._doseLogRepository,
    required this._medicationRepository,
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
  final MedicationRepository _medicationRepository;
  final String _uid;
  final DateTime Function() _now;

  StreamSubscription<List<Schedule>>? _scheduleSub;
  StreamSubscription<List<DoseLog>>? _logSub;
  StreamSubscription<List<Medication>>? _medicationSub;
  Timer? _timer;

  List<Schedule> _scheduleList = const [];
  List<DoseLog> _logList = const [];
  List<Medication> _medicationList = const [];
  bool _hasSchedules = false;
  bool _hasLogs = false;
  bool _hasMedications = false;

  late DateTime _day;
  List<TodayDose> _doses = const [];
  TodayStatus _status = TodayStatus.loading;
  bool _actionFailed = false;
  bool _disposed = false;

  /// Ekran durumu.
  TodayStatus get status => _status;

  /// Gösterilen gün (saat bilgisi yok).
  DateTime get day => _day;

  /// Günün dozları, doz anına göre sıralı.
  List<TodayDose> get doses => _doses;

  /// Günün toplam doz sayısı.
  int get totalCount => _doses.length;

  /// Alınan doz sayısı.
  int get takenCount =>
      _doses.where((d) => d.slot.status == DoseStatus.taken).length;

  /// Son "aldım / atla" kaydı başarısız oldu mu.
  bool get actionFailed => _actionFailed;

  /// Dozu "aldım" olarak işaretler.
  Future<void> take(DoseSlot slot) => _record(slot, DoseStatus.taken);

  /// Dozu "atla" olarak işaretler.
  Future<void> skip(DoseSlot slot) => _record(slot, DoseStatus.skipped);

  /// Kayıt hatası uyarısı gösterildikten sonra çağrılır.
  void clearActionFailure() {
    if (!_actionFailed) return;
    _actionFailed = false;
    _notify();
  }

  /// Dozları şimdiki ana göre yeniden hesaplar; gün değiştiyse kayıt akışını
  /// yeni güne bağlar.
  void refresh() {
    if (_disposed || _status == TodayStatus.error) return;

    final today = _dateOnly(_now());
    if (today != _day) {
      _day = today;
      unawaited(_logSub?.cancel());
      _logList = const [];
      _subscribeLogs();
    }
    _recompute();
  }

  /// Akışları yeniden dinlemeye başlar (hata sonrası "tekrar dene").
  void retry() {
    if (_disposed) return;

    _cancelSubscriptions();
    _status = TodayStatus.loading;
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
    _day = _dateOnly(_now());
    _hasSchedules = false;
    _hasLogs = false;
    _hasMedications = false;

    _scheduleSub = _scheduleRepository.watchAll(_uid).listen((list) {
      _scheduleList = list;
      _hasSchedules = true;
      _recompute();
    }, onError: _onError);

    _subscribeLogs();

    _medicationSub = _medicationRepository.watchAll(_uid).listen((list) {
      _medicationList = list;
      _hasMedications = true;
      _recompute();
    }, onError: _onError);
  }

  /// Gösterilen günün doz kayıtlarını dinler.
  void _subscribeLogs() {
    final next = DateTime(_day.year, _day.month, _day.day + 1);
    _logSub = _doseLogRepository.watchRange(_uid, _day, next).listen((list) {
      _logList = list;
      _hasLogs = true;
      _recompute();
    }, onError: _onError);
  }

  void _cancelSubscriptions() {
    unawaited(_scheduleSub?.cancel());
    unawaited(_logSub?.cancel());
    unawaited(_medicationSub?.cancel());
  }

  void _onError(Object _) {
    _doses = const [];
    _status = TodayStatus.error;
    _notify();
  }

  /// Üç akış da veri verdiyse dozları yeniden hesaplar.
  void _recompute() {
    if (!(_hasSchedules && _hasLogs && _hasMedications)) return;

    final names = {for (final m in _medicationList) m.id: m.name};
    final slots = DoseCalculator.slotsForDay(
      day: _day,
      schedules: _scheduleList,
      logs: _logList,
      now: _now(),
    );

    _doses = List.unmodifiable([
      for (final slot in slots)
        if (names[slot.medicationId] case final name?)
          TodayDose(slot: slot, medicationName: name),
    ]);
    _status = TodayStatus.ready;
    _notify();
  }

  /// Dozun sonucunu kaydeder. Sonuçlanmış doz tekrar işaretlenmez.
  Future<void> _record(DoseSlot slot, DoseStatus status) async {
    if (slot.status == DoseStatus.taken || slot.status == DoseStatus.skipped) {
      return;
    }

    _actionFailed = false;
    final log = DoseLog(
      id: DoseLogRepository.idFor(slot.scheduleId, slot.scheduledAt),
      scheduleId: slot.scheduleId,
      medicationId: slot.medicationId,
      scheduledAt: slot.scheduledAt,
      status: status,
      actedAt: _now(),
    );

    try {
      await _doseLogRepository.save(_uid, log);
    } catch (_) {
      _actionFailed = true;
      _notify();
    }
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}