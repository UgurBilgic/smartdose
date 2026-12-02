// lib/viewmodels/medication_list_viewmodel.dart
//
// "İlaçlarım" listesinin durumunu yöneten ViewModel.
//
// MedicationRepository.watchAll akışını dinler; liste her değiştiğinde
// (ekleme, silme, başka cihazdan değişiklik) kendiliğinden güncellenir.
// Akış hata verirse durum [MedicationListStatus.error] olur ve [retry] ile
// yeniden dinlenir. Silme başarısız olursa [deleteFailed] doğru olur; ekran
// uyarıyı gösterdikten sonra [clearDeleteFailure] çağırır.
//
// İlaç silinince o ilaca bağlı doz planları da silinir (yetim plan kalmasın,
// hatırlatma ve istatistik bozulmasın).
//
// Liste her güncellendiğinde yerel katalogla olası ilaç etkileşimleri
// hesaplanır ([interactionWarnings]).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/interaction_checker.dart';
import '../models/medication.dart';
import '../repositories/medication_repository.dart';
import '../repositories/schedule_repository.dart';

/// Liste ekranının durumu.
enum MedicationListStatus {
  /// İlk veri bekleniyor.
  loading,

  /// Liste yüklendi (boş olabilir).
  ready,

  /// Liste okunamadı.
  error,
}

/// Kullanıcının ilaç listesini izleyen ve silen ViewModel.
class MedicationListViewModel extends ChangeNotifier {
  MedicationListViewModel({
    required this._repository,
    required this._scheduleRepository,
    required this._uid,
    this._interactionChecker = const InteractionChecker(),
  }) {
    _subscribe();
  }

  final MedicationRepository _repository;
  final ScheduleRepository _scheduleRepository;
  final String _uid;
  final InteractionChecker _interactionChecker;

  StreamSubscription<List<Medication>>? _subscription;
  List<Medication> _medications = const [];
  List<InteractionWarning> _interactionWarnings = const [];
  MedicationListStatus _status = MedicationListStatus.loading;
  bool _deleteFailed = false;
  bool _disposed = false;

  /// Liste durumu.
  MedicationListStatus get status => _status;

  /// İlaçlar, son kullanma tarihine göre (en yakın önce).
  List<Medication> get medications => _medications;

  /// Listedeki ilaçlar arasında bulunan olası etkileşimler (ciddi olan önce).
  List<InteractionWarning> get interactionWarnings => _interactionWarnings;

  /// Son silme işlemi başarısız oldu mu.
  bool get deleteFailed => _deleteFailed;

  /// Listeyi yeniden dinlemeye başlar (hata sonrası "tekrar dene").
  ///
  /// Eski dinleme bırakılır (bırakılan dinlemeden artık olay gelmez) ve yeni
  /// akış beklenmeden, hemen açılır. Durum [MedicationListStatus.loading]
  /// olur.
  void retry() {
    if (_disposed) return;

    unawaited(_subscription?.cancel());
    _status = MedicationListStatus.loading;
    _notify();
    _subscribe();
  }

  /// [medicationId] kimlikli ilacı ve ona bağlı doz planlarını siler.
  /// Liste, akıştan güncellenir.
  ///
  /// Önce ilaç silinir; ilaç silinemezse planlara dokunulmaz ve
  /// [deleteFailed] doğru olur. Planlar silinemezse ilaç yine silinmiş
  /// sayılır: Bugün ekranı ve hatırlatmalar ilacı olmayan planları zaten
  /// gösterir/planlamaz, bu yüzden kullanıcıya hata gösterilmez.
  Future<void> delete(String medicationId) async {
    _deleteFailed = false;
    try {
      await _repository.delete(_uid, medicationId);
    } catch (_) {
      _deleteFailed = true;
      _notify();
      return;
    }

    try {
      await _scheduleRepository.deleteForMedication(_uid, medicationId);
    } catch (_) {
      // Yetim planlar arayüzde gizlenir; sessizce geçilir.
    }
  }

  /// Silme hatası uyarısı gösterildikten sonra çağrılır.
  void clearDeleteFailure() {
    if (!_deleteFailed) return;
    _deleteFailed = false;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  /// Repository akışını dinlemeye başlar.
  void _subscribe() {
    _subscription = _repository.watchAll(_uid).listen(
      (medications) {
        _medications = List.unmodifiable(medications);
        _interactionWarnings =
            List.unmodifiable(_interactionChecker.check(_medications));
        _status = MedicationListStatus.ready;
        _notify();
      },
      onError: (Object _) {
        _medications = const [];
        _interactionWarnings = const [];
        _status = MedicationListStatus.error;
        _notify();
      },
    );
  }

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}