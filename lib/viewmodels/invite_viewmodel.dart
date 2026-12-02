// lib/viewmodels/invite_viewmodel.dart
//
// Hastanın "Bakıcı davet et" ekranının ViewModel'i.
//
// [create] 6 haneli bir kod üretir ve 24 saat geçerli bir davet kaydeder.
// Kod başka bir davette kullanılıyorsa (çok düşük olasılık) en fazla
// [_maxAttempts] kez yeni kod denenir. Başarısızlıkta durum
// [InviteStatus.failed] olur; ekran "tekrar dene" sunar.

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/errors/care_link_failure.dart';
import '../core/utils/invite_code.dart';
import '../models/caregiver_invite.dart';
import '../repositories/care_link_repository.dart';

/// Davet ekranının durumu.
enum InviteStatus {
  /// Henüz kod istenmedi.
  idle,

  /// Kod oluşturuluyor.
  creating,

  /// Kod hazır.
  ready,

  /// Kod oluşturulamadı.
  failed,
}

/// Bakıcı davet kodunu oluşturan ViewModel.
class InviteViewModel extends ChangeNotifier {
  /// [now] şimdiki anı, [random] kod üretecini verir; verilmezse sistem saati
  /// ve güvenli rastgele üreteç kullanılır.
  InviteViewModel({
    required this._repository,
    required this._patientUid,
    required this._patientName,
    DateTime Function()? now,
    Random? random,
  })  : _now = now ?? DateTime.now,
        _random = random ?? Random.secure();

  /// Kod çakışmasında en fazla bu kadar kod denenir.
  static const int _maxAttempts = 3;

  final CareLinkRepository _repository;
  final String _patientUid;
  final String _patientName;
  final DateTime Function() _now;
  final Random _random;

  InviteStatus _status = InviteStatus.idle;
  CaregiverInvite? _invite;
  bool _disposed = false;

  /// Ekranın durumu.
  InviteStatus get status => _status;

  /// Hazır davet; [status] ready değilse null.
  CaregiverInvite? get invite => _invite;

  /// Yeni bir davet kodu oluşturur. Oluşturma sürerken tekrar çağrılırsa
  /// yok sayılır.
  Future<void> create() async {
    if (_status == InviteStatus.creating || _disposed) return;

    _status = InviteStatus.creating;
    _invite = null;
    _notify();

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final createdAt = _now();
      final invite = CaregiverInvite(
        code: InviteCode.generate(_random),
        patientUid: _patientUid,
        patientName: _patientName,
        createdAt: createdAt,
        expiresAt: createdAt.add(InviteCode.validity),
      );
      try {
        await _repository.createInvite(invite);
        _invite = invite;
        _status = InviteStatus.ready;
        _notify();
        return;
      } on CareLinkFailure catch (failure) {
        if (failure.code == CareLinkFailureCode.codeTaken) continue;
        break;
      } catch (_) {
        break;
      }
    }

    _status = InviteStatus.failed;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Dinleyicileri bilgilendirir; dispose edildikten sonra çağrılmaz.
  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
