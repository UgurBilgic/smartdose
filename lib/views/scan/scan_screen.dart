// lib/views/scan/scan_screen.dart
//
// Karekod tarama ekranı.
//
// Kamera önizlemesi, tarama çerçevesi ve yönlendirme/hata metnini gösterir.
// Durumu ekranın kendi ScanViewModel'i yönetir. Geçerli bir karekod
// okunduğunda [onScanned] bir kez çağrılır; ekran bu çağrı tamamlanana kadar
// yeni okumaları yok sayar, sonra taramayı yeniden başlatır. Böylece çağıran
// ekran, onay ekranını açıp `await` ile dönüşü bekleyebilir.
//
// Kamera [scannerBuilder] ile verilir; varsayılanı gerçek kameradır, testlerde
// sahte bir tarayıcı takılır.

import 'package:flutter/material.dart';

import '../../core/utils/gs1_parser.dart';
import '../../l10n/app_localizations.dart';
import '../../viewmodels/scan_viewmodel.dart';
import 'widgets/camera_scanner.dart';

/// Kamera görüntüsünü üreten fonksiyon: bulunan metni [onCode], kamera
/// hatasını [onError] ile bildirmelidir.
typedef ScannerBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onCode,
  VoidCallback onError,
);

Widget _defaultScannerBuilder(
  BuildContext context,
  ValueChanged<String> onCode,
  VoidCallback onError,
) {
  return CameraScanner(onCode: onCode, onError: onError);
}

/// İlaç kutusundaki ITS karekodunu okutan ekran.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.onScanned,
    this.scannerBuilder = _defaultScannerBuilder,
  });

  /// Geçerli bir karekod okunduğunda çağrılır. Dönen Future tamamlanana kadar
  /// yeni okumalar yok sayılır.
  final Future<void> Function(Gs1Data data) onScanned;

  /// Kamera görüntüsünü üreten fonksiyon.
  final ScannerBuilder scannerBuilder;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ScanViewModel _viewModel = ScanViewModel();

  /// [ScanScreen.onScanned] çalışırken doğrudur.
  bool _handling = false;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  /// Geçerli karekod okunduğunda çağıran ekrana bildirir.
  void _onViewModelChanged() {
    final result = _viewModel.result;
    if (_viewModel.status == ScanStatus.scanned && result != null) {
      if (_handling) return;
      _handling = true;
      _handleScan(result);
    }
  }

  Future<void> _handleScan(Gs1Data data) async {
    try {
      await widget.onScanned(data);
    } finally {
      _handling = false;
      if (mounted) _viewModel.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final status = _viewModel.status;

            if (status == ScanStatus.cameraUnavailable) {
              return _CameraUnavailableView(onRetry: _viewModel.reset);
            }

            final isInvalid = status == ScanStatus.invalid;
            return Stack(
              fit: StackFit.expand,
              children: [
                widget.scannerBuilder(
                  context,
                  _viewModel.onCodeDetected,
                  _viewModel.onCameraError,
                ),
                const _ScanFrame(),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: _Hint(
                    message: isInvalid ? l10n.scanInvalid : l10n.scanInstruction,
                    isError: isInvalid,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Karekodun yerleştirileceği alanı gösteren çerçeve.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: IgnorePointer(
        child: Container(
          width: 240,
          height: 240,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 3),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

/// Kamera görüntüsünün altındaki yönlendirme ya da hata kutusu. Hata durumu
/// renk, ikon ve yazıyla birlikte gösterilir.
class _Hint extends StatelessWidget {
  const _Hint({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = isError ? colors.errorContainer : colors.inverseSurface;
    final foreground =
        isError ? colors.onErrorContainer : colors.onInverseSurface;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.qr_code_scanner,
                color: foreground,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyLarge?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kamera açılamadığında gösterilen açıklama ve "tekrar dene" düğmesi.
class _CameraUnavailableView extends StatelessWidget {
  const _CameraUnavailableView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.scanCameraUnavailable,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}