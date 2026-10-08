// test/core/theme/status_colors_test.dart
//
// StatusColors tema uzantısının birim testleri.
//
// Üç şeyi doğrular:
//   1. lerp (palet geçişi) uç noktalarda doğru renkleri verir.
//   2. copyWith yalnızca istenen alanı değiştirir.
//   3. Tüm yazı/zemin çiftleri WCAG AA kontrast eşiğini (4.5:1) geçer.
//      Bu test, renkler ileride değiştirilirse erişilebilirliğin
//      sessizce bozulmasını engeller.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/status_colors.dart';

/// İki renk arasındaki WCAG kontrast oranını hesaplar (1:1 ile 21:1 arası).
double _contrastRatio(Color a, Color b) {
  final luminanceA = a.computeLuminance();
  final luminanceB = b.computeLuminance();
  final lighter = luminanceA > luminanceB ? luminanceA : luminanceB;
  final darker = luminanceA > luminanceB ? luminanceB : luminanceA;
  return (lighter + 0.05) / (darker + 0.05);
}

/// İki rengin aynı olduğunu 8 bitlik ARGB değeri üzerinden karşılaştırır.
/// (Ondalık yuvarlama farklarından etkilenmemek için.)
void _expectSameColor(Color actual, Color expected) {
  expect(actual.toARGB32(), expected.toARGB32());
}

void main() {
  group('StatusColors.lerp', () {
    test('t = 0 iken ilk paletin renklerini verir', () {
      final result = StatusColors.light.lerp(StatusColors.dark, 0);

      _expectSameColor(
        result.taken.background,
        StatusColors.light.taken.background,
      );
      _expectSameColor(
        result.missed.foreground,
        StatusColors.light.missed.foreground,
      );
    });

    test('t = 1 iken ikinci paletin renklerini verir', () {
      final result = StatusColors.light.lerp(StatusColors.dark, 1);

      _expectSameColor(
        result.taken.background,
        StatusColors.dark.taken.background,
      );
      _expectSameColor(
        result.pending.foreground,
        StatusColors.dark.pending.foreground,
      );
    });

    test('diğer taraf StatusColors değilse kendisini döndürür', () {
      final result = StatusColors.light.lerp(null, 0.5);

      expect(result, same(StatusColors.light));
    });
  });

  group('StatusColors.copyWith', () {
    test('yalnızca verilen alanı değiştirir', () {
      const custom = StatusColorPair(
        background: Color(0xFF000000),
        foreground: Color(0xFFFFFFFF),
      );

      final copy = StatusColors.light.copyWith(taken: custom);

      expect(copy.taken, same(custom));
      expect(copy.skipped, same(StatusColors.light.skipped));
      expect(copy.missed, same(StatusColors.light.missed));
      expect(copy.pending, same(StatusColors.light.pending));
    });
  });

  group('Erişilebilirlik: WCAG AA kontrast (en az 4.5:1)', () {
    final palettes = <String, StatusColors>{
      'açık': StatusColors.light,
      'koyu': StatusColors.dark,
    };

    palettes.forEach((paletteName, colors) {
      final pairs = <String, StatusColorPair>{
        'alındı': colors.taken,
        'atlandı': colors.skipped,
        'kaçırıldı': colors.missed,
        'bekliyor': colors.pending,
      };

      pairs.forEach((pairName, pair) {
        test('$paletteName tema, $pairName durumu', () {
          final ratio = _contrastRatio(pair.foreground, pair.background);

          expect(ratio, greaterThanOrEqualTo(4.5));
        });
      });
    });
  });
}