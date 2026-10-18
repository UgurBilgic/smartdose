// lib/views/scan/widgets/camera_scanner.dart
//
// mobile_scanner'ı sarmalayan kamera önizlemesi.
//
// Yalnızca GS1 DataMatrix (ITS karekodu) biçimini arar. Bulunan ilk ham metni
// [onCode] ile, kamera hatasını (izin verilmedi, kamera yok) [onError] ile
// bildirir. Paket platform kanalı kullandığı için bu widget'ın birim testi
// yoktur; ScanScreen testlerinde yerine sahte bir tarayıcı takılır.
//
// Kontrolcünün yaşam döngüsü bu widget'a aittir: widget ağaçtan çıkarılıp
// yeniden eklenince kamera yeniden başlatılır ("tekrar dene" böyle çalışır).

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Karekod arayan canlı kamera görüntüsü.
class CameraScanner extends StatefulWidget {
  const CameraScanner({
    super.key,
    required this.onCode,
    required this.onError,
  });

  /// Kamera bir karekod bulduğunda ham metinle çağrılır.
  final ValueChanged<String> onCode;

  /// Kamera açılamadığında çağrılır.
  final VoidCallback onError;

  @override
  State<CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<CameraScanner> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.dataMatrix],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Karedeki ilk dolu karekod metnini iletir.
  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.isNotEmpty) {
        widget.onCode(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      errorBuilder: (context, error) {
        // build sırasında durum değiştirilemez; çerçeve sonrasına ertelenir.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onError();
        });
        return const SizedBox.shrink();
      },
    );
  }
}