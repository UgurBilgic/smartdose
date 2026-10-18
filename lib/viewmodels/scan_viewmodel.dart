// lib/viewmodels/scan_viewmodel.dart
//
// Karekod tarama ekranının durumunu yöneten ViewModel.
//
// Kamera paketine bağımlı değildir: ekran, okuyucunun verdiği ham metni
// [onCodeDetected] ile iletir; ViewModel metni Gs1Parser ile çözer.
// Kamera her karede aynı kodu yeniden bildirdiği için:
//  - Geçerli bir kod okunduktan sonra gelen okumalar yok sayılır.
//  - Aynı geçersiz kod art arda bildirilirse yalnızca ilki işlenir
//    (ekran titremesin).
// [reset] ile yeni taramaya başlanır.

import 'package:flutter/foundation.dart';

import '../core/utils/gs1_parser.dart';

/// Tarama ekranının durumu.
enum ScanStatus {
  /// Kod aranıyor.
  scanning,

  /// Geçerli bir ITS karekodu okundu; sonuç [ScanViewModel.result] içinde.
  scanned,

  /// Okunan kod ITS karekodu değil ya da çözülemedi.
  invalid,

  /// Kamera açılamadı (izin verilmedi ya da kamera kullanılamıyor).
  cameraUnavailable,
}

/// Karekod okuma sonucunu ve tarama durumunu yöneten ViewModel.
class ScanViewModel extends ChangeNotifier {
  ScanStatus _status = ScanStatus.scanning;
  Gs1Data? _result;

  /// Son reddedilen ham metin; aynı kodun tekrar bildirimini yok saymak için.
  String? _lastRejected;

  /// Tarama durumu.
  ScanStatus get status => _status;

  /// Okunan ilaç bilgisi; yalnızca [ScanStatus.scanned] iken doludur.
  Gs1Data? get result => _result;

  /// Okuyucunun bulduğu ham metni işler.
  void onCodeDetected(String raw) {
    if (_status == ScanStatus.scanned ||
        _status == ScanStatus.cameraUnavailable) {
      return;
    }
    if (raw == _lastRejected) return;

    try {
      _result = Gs1Parser.parse(raw);
      _status = ScanStatus.scanned;
      _lastRejected = null;
    } on FormatException {
      _result = null;
      _status = ScanStatus.invalid;
      _lastRejected = raw;
    }
    notifyListeners();
  }

  /// Kamera açılamadığında çağrılır.
  void onCameraError() {
    if (_status == ScanStatus.cameraUnavailable) return;
    _result = null;
    _status = ScanStatus.cameraUnavailable;
    notifyListeners();
  }

  /// Yeni bir taramaya başlar; sonucu ve reddedilen kodu unutur.
  void reset() {
    if (_status == ScanStatus.scanning) return;
    _result = null;
    _lastRejected = null;
    _status = ScanStatus.scanning;
    notifyListeners();
  }
}