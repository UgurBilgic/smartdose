// lib/views/common/widgets/dose_status_chip.dart
//
// Bir doz durumunu (alındı, atlandı, kaçırıldı, bekliyor) ortak
// StatusChip etiketiyle gösterir.
//
// DoseStatus yalnızca kayda geçen üç durumu içerir; "bekliyor" saklanmaz,
// arayüzde türetilir. Bu yüzden kayıtlı bir durum için DoseStatusChip(...),
// zamanı gelmemiş ya da henüz kaydı olmayan doz için DoseStatusChip.pending()
// kullanılır.
//
// Durum yalnızca renkle anlatılmaz: her durumun ikonu ve yazısı farklıdır,
// böylece renk körü kullanıcılar için de ayırt edilebilir. Metinler .arb
// dosyasından, renkler temadan (StatusColors) gelir; bu dosyada renk kodu
// ya da gömülü metin yoktur. Eşleme views katmanında kalır, modeller
// arayüze bağımlı olmaz.

import 'package:flutter/material.dart';

import '../../../core/theme/status_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/enums/dose_status.dart';
import 'status_chip.dart';

/// Doz durumunu renk, ikon ve yazıyla gösteren etiket.
class DoseStatusChip extends StatelessWidget {
  /// Kayıtlı bir doz durumu için etiket.
  const DoseStatusChip(DoseStatus status, {super.key}) : _status = status;

  /// Henüz kaydı olmayan ya da zamanı gelmemiş doz için "Bekliyor" etiketi.
  const DoseStatusChip.pending({super.key}) : _status = null;

  /// Gösterilecek durum; null ise "bekliyor" anlamına gelir.
  final DoseStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = StatusColors.of(context);

    // Her durum için metin, ikon ve renk çifti tek yerde eşlenir.
    final (label, icon, pair) = switch (_status) {
      DoseStatus.taken => (
          l10n.doseStatusTaken,
          Icons.check_circle,
          colors.taken,
        ),
      DoseStatus.skipped => (
          l10n.doseStatusSkipped,
          Icons.skip_next,
          colors.skipped,
        ),
      DoseStatus.missed => (
          l10n.doseStatusMissed,
          Icons.cancel,
          colors.missed,
        ),
      null => (
          l10n.doseStatusPending,
          Icons.schedule,
          colors.pending,
        ),
    };

    return StatusChip(label: label, icon: icon, colors: pair);
  }
}