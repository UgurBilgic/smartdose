// lib/viewmodels/caregiver_home_viewmodel.dart
//
// Bakıcının "Hastalarım" ekranının ViewModel'i.
//
// Bakıcının bağlantılarını canlı izler (yükleniyor / hazır / hata, tekrar
// dene). [link] girilen davet kodunu doğrular: biçim (6 rakam), davetin
// varlığı, süresi ve bakıcının kendi davetini girmemesi. Geçerliyse
// bağlantıyı kaydeder (zaten bağlıysa yeniden yazmaz); liste akıştan
// güncellenir. Hata kodu [linkFailure]'da tutulur; ekran gösterdikten
// sonra [clearLinkFailure] çağırır.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/care_link_failure.dart';
import '../core/utils/invite_code.dart';
import '../models/care_link.dart';
import '../repositories/care_link_repository.dart';

/// Hastalarım listesinin durumu.
enum CaregiverHomeStatus {
  /// İlk veri bekleniyor.
  loading,

  /// Liste yüklendi (boş olabilir).
  ready,

  /// Liste okunamadı.
  error,
}

/// Bakıcının bağlı hastalarını izleyen ve davet koduyla hasta ekleyen
/// ViewModel.
class CaregiverHomeViewModel extends ChangeNotifier {
  /// [now] şimdiki anı üretir; verilmezse sistem saati kullanılır.
  CaregiverHomeViewModel({
    required this._repository,
    required this._caregiverUid,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _subscribe();
  }

  final CareLinkRepository _repository;
  final String _caregiverUid;
  final DateTime Function() _now;

  StreamSubscription<List<CareLink>>? _subscription;
  List<CareLink> _links = const [];
  CaregiverHomeStatus _status = CaregiverHomeStatus.loading;
  bool _isLinking = false;
  CareLinkFailureCode? _linkFailure;
  bool _disposed = false;

  /// Liste durumu.
  CaregiverHomeStatus get status => _status;

  /// Bağlı hastalar (hasta adına göre).
  List<CareLink> get links => _links;

  /// Davet kodu doğrulanıyor / bağlantı kaydediliyor mu.
  bool get isLinking => _isLinking;

  /// Son bağlanma denemesinin hatası; yoksa null.
  CareLinkFailureCode? get linkFailure => _linkFailure;

  /// Listeyi yeniden dinlemeye başlar (hata sonrası "tekrar dene").
  void retry() {
    if (_disposed) return;
    unawaited(_subscription?.cancel());
    _status = CaregiverHomeStatus.loading;
    _notify();
    _subscribe();
  }

  /// [rawCode] davet koduyla hastaya bağlanır. Başarılıysa bağlanılan
  /// hastanın adını, değilse null döndürür ([linkFailure] dolar).
  Future<String?> link(String rawCode) async {
    if (_isLinking || _disposed) return null;
    _linkFailure = null;

    final code = InviteCode.normalize(rawCode);
    if (code == null) {
      _linkFailure = CareLinkFailureCode.invalidCode;
      _notify();
      return null;
    }

    _isLinking = true;
    _notify();
    try {
      final invite = await _repository.getInvite(code);
      final now = _now();
      if (invite == null || invite.patientUid == _caregiverUid) {
        _linkFailure = CareLinkFailureCode.notFound;
        return null;
      }
      if (invite.isExpiredAt(now)) {
        _linkFailure = CareLinkFailureCode.expired;
        return null;
      }

      final id = CareLinkRepository.idFor(invite.patientUid, _caregiverUid);
      // Zaten bağlıysa yeniden yazılmaz (kurallar bağlantı güncellemeyi
      // reddeder); başarılı sayılır.
      if (_links.any((link) => link.id == id)) return invite.patientName;

      await _repository.saveLink(CareLink(
        id: id,
        patientUid: invite.patientUid,
        caregiverUid: _caregiverUid,
        patientName: invite.patientName,
        inviteCode: code,
        createdAt: now,
      ));
      return invite.patientName;
    } on CareLinkFailure catch (failure) {
      _linkFailure = failure.code;
      return null;
    } catch (_) {
      _linkFailure = CareLinkFailureCode.unknown;
      return null;
    } finally {
      _isLinking = false;
      _notify();
    }
  }

  /// Bağlanma hatası gösterildikten sonra çağrılır.
  void clearLinkFailure() {
    if (_linkFailure == null) return;
    _linkFailure = null;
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
    _subscription = _repository.watchForCaregiver(_caregiverUid).listen(
      (links) {
        _links = List.unmodifiable(links);
        _status = CaregiverHomeStatus.ready;
        _notify();
      },
      onError: (Object _) {
        _links = const [];
        _status = CaregiverHomeStatus.error;
        _notify();
      },
    );
  }

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
