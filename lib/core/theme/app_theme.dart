// lib/core/theme/app_theme.dart
//
// Uygulamanın açık ve koyu temalarını üreten sınıf.
//
// Tüm renkler tek bir tohum renkten (teal) Material 3 tarafından türetilir;
// böylece kontrast oranları hazır ve tutarlı gelir. Köşe yuvarlaklıkları ve
// minimum dokunma alanı gibi ölçüler burada sabit olarak tanımlıdır ve
// ekranlardaki özel widget'lar da aynı sabitleri kullanabilir.

import 'package:flutter/material.dart';

import 'status_colors.dart';

/// Uygulama temalarına tek noktadan erişim sağlar.
abstract final class AppTheme {
  /// Marka tohum rengi (teal). Tüm renk paleti buradan türetilir.
  static const Color seedColor = Color(0xFF0F766E);

  /// Kartların köşe yarıçapı.
  static const double cardRadius = 16;

  /// Buton ve metin alanlarının köşe yarıçapı.
  static const double controlRadius = 12;

  /// Dokunulabilir öğelerin minimum yüksekliği (erişilebilirlik için 48 dp).
  static const double minTouchTarget = 48;

  /// Açık tema.
  static ThemeData get light => _build(Brightness.light, StatusColors.light);

  /// Koyu tema.
  static ThemeData get dark => _build(Brightness.dark, StatusColors.dark);

  /// Verilen parlaklığa göre tema oluşturur.
  static ThemeData _build(Brightness brightness, StatusColors statusColors) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    // Varsayılan Material 3 yazı stilleri bu temel üzerinden alınır.
    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );

    return base.copyWith(
      // Gövde yazıları en az 16 sp olacak şekilde büyütüldü (okunabilirlik).
      textTheme: base.textTheme.copyWith(
        bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16),
        bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 14),
      ),

      // Kartlar: gölgesiz, ince çerçeveli, yuvarlak köşeli.
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),

      // Dolu buton: ana eylemler için.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, minTouchTarget),
          shape: controlShape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Çerçeveli buton: ikincil eylemler için.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, minTouchTarget),
          shape: controlShape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Metin alanları: butonlarla aynı köşe yuvarlaklığı.
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),

      // Doz durumu renkleri bu uzantı üzerinden okunur.
      extensions: <ThemeExtension<dynamic>>[statusColors],
    );
  }
}