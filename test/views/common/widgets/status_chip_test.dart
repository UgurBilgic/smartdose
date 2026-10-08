// test/views/common/widgets/status_chip_test.dart
//
// StatusChip widget'ının testleri.
//
// Doğrulananlar:
//   1. Etiket yazısı ve ikon ekranda görünür.
//   2. Yazı, ikon ve zemin, verilen renk çiftinin renklerini kullanır.
//   3. Hem açık hem koyu temada hata vermeden çizilir.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/core/theme/status_colors.dart';
import 'package:smartdose/views/common/widgets/status_chip.dart';

/// Etiketi verilen tema içinde ekrana yerleştirir.
Future<void> _pumpChip(
  WidgetTester tester, {
  required ThemeData theme,
  required StatusColorPair colors,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Center(
          child: StatusChip(
            label: 'Alındı',
            icon: Icons.check,
            colors: colors,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('StatusChip', () {
    testWidgets('etiket yazısını ve ikonu gösterir', (tester) async {
      await _pumpChip(
        tester,
        theme: AppTheme.light,
        colors: StatusColors.light.taken,
      );

      expect(find.text('Alındı'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('yazı, ikon ve zemin verilen renkleri kullanır', (
      tester,
    ) async {
      final colors = StatusColors.light.missed;

      await _pumpChip(tester, theme: AppTheme.light, colors: colors);

      // Yazı rengi.
      final text = tester.widget<Text>(find.text('Alındı'));
      expect(text.style?.color, colors.foreground);

      // İkon rengi.
      final icon = tester.widget<Icon>(find.byIcon(Icons.check));
      expect(icon.color, colors.foreground);

      // Zemin rengi: etiketin kendi Container'ının dekorasyonundan okunur.
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(StatusChip),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, colors.background);
    });

    final themes = <String, (ThemeData, StatusColors)>{
      'açık': (AppTheme.light, StatusColors.light),
      'koyu': (AppTheme.dark, StatusColors.dark),
    };

    themes.forEach((name, entry) {
      testWidgets('$name temada hatasız çizilir', (tester) async {
        final (theme, colors) = entry;

        await _pumpChip(tester, theme: theme, colors: colors.pending);

        expect(find.byType(StatusChip), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });
}