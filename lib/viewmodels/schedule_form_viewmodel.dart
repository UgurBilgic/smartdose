// lib/viewmodels/schedule_form_viewmodel.dart
//
// Doz planı formunun durumunu ve kaydetme mantığını yöneten ViewModel.
//
// Form durumu burada tutulur: doz saatleri ("HH:mm", sıralı ve tekrarsız),
// seçili günler (1 = pazartesi ... 7 = pazar; varsayılan her gün),
// başlangıç ve isteğe bağlı bitiş tarihi (gün olarak; saat bilgisi atılır).
// Doz notu metin alanından [save] ile gelir.
//
// Doğrulama hataları [errors] içinde canlı hesaplanır, ancak kullanıcıya
// ilk kaydetme denemesinden sonra [visibleErrors] ile gösterilir; böylece
// form boşken hata uyarısı görünmez. Kayıt sürerken ya da başarıyla bitince
// gelen ikinci [save] çağrısı yok sayılır, aynı plan iki kez yazılmaz.

import 'package:flutter/foundation.dart';

import '../models/schedule.dart';
import '../repositories/schedule_repository.dart';

/// Kaydetme işleminin durumu.
enum ScheduleSaveStatus {
  /// Henüz kaydedilmedi.
  idle,

  /// Kayıt sürüyor.
  saving,

  /// Plan kaydedildi.
  saved,

  /// Kayıt başarısız oldu; yeniden denenebilir.
  failed,
}

/// Formda bulunabilecek doğrulama hataları.
enum ScheduleFormError {
  /// Hiç doz saati eklenmemiş.
  timesRequired,

  /// Hiç gün seçilmemiş.
  daysRequired,

  /// Bitiş tarihi başlangıç tarihinden önce.
  endBeforeStart,
}

/// Bir ilaç için yeni doz planı oluşturan ViewModel.
class ScheduleFormViewModel extends ChangeNotifier {
  /// [now] başlangıç tarihinin varsayılanını (bugün) üretir; verilmezse sistem
  /// saati kullanılır.
  ScheduleFormViewModel({
    required this._repository,
    required this._uid,
    required this.medicationId,
    DateTime Function()? now,
  }) {
    _startDate = _dateOnly((now ?? DateTime.now)());
  }

  final ScheduleRepository _repository;
  final String _uid;

  /// Planın bağlanacağı ilacın kimliği.
  final String medicationId;

  final List<String> _times = [];
  final Set<int> _days = {1, 2, 3, 4, 5, 6, 7};
  late DateTime _startDate;
  DateTime? _endDate;

  bool _showErrors = false;
  ScheduleSaveStatus _status = ScheduleSaveStatus.idle;
  bool _disposed = false;

  /// Doz saatleri, "HH:mm" biçiminde, sıralı.
  List<String> get times => List.unmodifiable(_times);

  /// Seçili günler, küçükten büyüğe.
  List<int> get days => List.unmodifiable(_days.toList()..sort());

  /// Başlangıç günü.
  DateTime get startDate => _startDate;

  /// Bitiş günü; yoksa plan süresiz.
  DateTime? get endDate => _endDate;

  /// Kaydetme durumu.
  ScheduleSaveStatus get status => _status;

  /// Formun şu anki tüm doğrulama hataları.
  Set<ScheduleFormError> get errors {
    final end = _endDate;
    return {
      if (_times.isEmpty) ScheduleFormError.timesRequired,
      if (_days.isEmpty) ScheduleFormError.daysRequired,
      if (end != null && end.isBefore(_startDate))
        ScheduleFormError.endBeforeStart,
    };
  }

  /// Kullanıcıya gösterilecek hatalar: ilk kaydetme denemesinden sonra
  /// [errors] ile aynıdır, öncesinde boştur.
  Set<ScheduleFormError> get visibleErrors =>
      _showErrors ? errors : const <ScheduleFormError>{};

  /// Doz saati ekler. Aynı saat zaten varsa eklemez ve false döndürür.
  ///
  /// [hour] 0-23, [minute] 0-59 dışındaysa [ArgumentError] fırlatır.
  bool addTime(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Geçersiz saat: $hour:$minute');
    }

    final time = '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
    if (_times.contains(time)) return false;

    _times
      ..add(time)
      ..sort();
    _notify();
    return true;
  }

  /// "HH:mm" biçimindeki doz saatini kaldırır.
  void removeTime(String time) {
    if (_times.remove(time)) _notify();
  }

  /// [day] gününü seçer ya da seçimden çıkarır (1-7 dışı [ArgumentError]).
  void toggleDay(int day) {
    if (day < DateTime.monday || day > DateTime.sunday) {
      throw ArgumentError('Gün 1 ile 7 arasında olmalı: $day');
    }
    if (!_days.remove(day)) _days.add(day);
    _notify();
  }

  /// Başlangıç gününü ayarlar; saat bilgisi atılır.
  void setStartDate(DateTime value) {
    _startDate = _dateOnly(value);
    _notify();
  }

  /// Bitiş gününü ayarlar; null plan süresiz demektir. Saat bilgisi atılır.
  void setEndDate(DateTime? value) {
    _endDate = value == null ? null : _dateOnly(value);
    _notify();
  }

  /// Planı doğrular ve kaydeder. Doğrulama hatası varsa yazmaz, hatalar
  /// [visibleErrors] ile görünür olur. Sonuç [status] ile bildirilir.
  Future<void> save({String? doseNote}) async {
    if (_status == ScheduleSaveStatus.saving ||
        _status == ScheduleSaveStatus.saved) {
      return;
    }

    _showErrors = true;
    if (errors.isNotEmpty) {
      _notify();
      return;
    }

    _status = ScheduleSaveStatus.saving;
    _notify();

    try {
      final note = doseNote?.trim();
      final schedule = Schedule(
        id: _repository.newId(_uid),
        medicationId: medicationId,
        times: List.of(_times),
        daysOfWeek: days,
        startDate: _startDate,
        endDate: _endDate,
        doseNote: (note == null || note.isEmpty) ? null : note,
      );
      await _repository.save(_uid, schedule);
      _status = ScheduleSaveStatus.saved;
    } catch (_) {
      _status = ScheduleSaveStatus.failed;
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}