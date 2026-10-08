// lib/core/theme/status_colors.dart
//
// Doz durumlarına (alındı, atlandı, kaçırıldı, bekliyor) ait renkleri tutan
// tema uzantısı.
//
// Neden ThemeExtension? Renkler açık ve koyu temada farklı olmalı. Bu
// uzantıyı ThemeData'ya kaydedersek hiçbir ekranda renk kodu yazmayız;
// ekranlar rengi her zaman StatusColors.of(context) ile okur.

import 'package:flutter/material.dart';

/// Tek bir doz durumunun renk çifti: zemin rengi ve üzerindeki yazı/ikon rengi.
@immutable
class StatusColorPair {
  const StatusColorPair({
    required this.background,
    required this.foreground,
  });

  /// Durum etiketinin veya kartının zemin rengi.
  final Color background;

  /// Zemin üzerinde görünen yazı ve ikon rengi.
  final Color foreground;

  /// İki renk çifti arasında geçiş yapar (tema değişirken animasyon için).
  static StatusColorPair lerp(StatusColorPair a, StatusColorPair b, double t) {
    return StatusColorPair(
      background: Color.lerp(a.background, b.background, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
    );
  }
}

/// Doz durumlarının tema renklerini barındıran uzantı.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.taken,
    required this.skipped,
    required this.missed,
    required this.pending,
  });

  /// Doz alındı.
  final StatusColorPair taken;

  /// Kullanıcı dozu bilinçli olarak atladı.
  final StatusColorPair skipped;

  /// Doz saati geçti ve işlem yapılmadı.
  final StatusColorPair missed;

  /// Doz saati henüz gelmedi.
  final StatusColorPair pending;

  /// Açık tema renkleri. Her çiftte yazı/zemin kontrastı yüksektir.
  static const StatusColors light = StatusColors(
    taken: StatusColorPair(
      background: Color(0xFFDDF3E4),
      foreground: Color(0xFF14532D),
    ),
    skipped: StatusColorPair(
      background: Color(0xFFFFF1CC),
      foreground: Color(0xFF7A4F00),
    ),
    missed: StatusColorPair(
      background: Color(0xFFFDE2E1),
      foreground: Color(0xFF8A1C1C),
    ),
    pending: StatusColorPair(
      background: Color(0xFFE6EBEA),
      foreground: Color(0xFF3D4443),
    ),
  );

  /// Koyu tema renkleri. Zemin koyulaşır, yazı açılır.
  static const StatusColors dark = StatusColors(
    taken: StatusColorPair(
      background: Color(0xFF1B4D2E),
      foreground: Color(0xFFB7E4C7),
    ),
    skipped: StatusColorPair(
      background: Color(0xFF5A4300),
      foreground: Color(0xFFFFE08A),
    ),
    missed: StatusColorPair(
      background: Color(0xFF5C1F1F),
      foreground: Color(0xFFFFB4B0),
    ),
    pending: StatusColorPair(
      background: Color(0xFF2E3534),
      foreground: Color(0xFFC8D0CF),
    ),
  );

  /// Aktif temadan uzantıyı okur. Kayıtlı değilse açık tema renklerine döner.
  static StatusColors of(BuildContext context) {
    final colors = Theme.of(context).extension<StatusColors>();
    assert(
      colors != null,
      'StatusColors, ThemeData.extensions listesine kaydedilmemiş.',
    );
    return colors ?? light;
  }

  @override
  StatusColors copyWith({
    StatusColorPair? taken,
    StatusColorPair? skipped,
    StatusColorPair? missed,
    StatusColorPair? pending,
  }) {
    return StatusColors(
      taken: taken ?? this.taken,
      skipped: skipped ?? this.skipped,
      missed: missed ?? this.missed,
      pending: pending ?? this.pending,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      taken: StatusColorPair.lerp(taken, other.taken, t),
      skipped: StatusColorPair.lerp(skipped, other.skipped, t),
      missed: StatusColorPair.lerp(missed, other.missed, t),
      pending: StatusColorPair.lerp(pending, other.pending, t),
    );
  }
}