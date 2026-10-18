// test/views/stats/stats_placeholder_screen_test.dart
//
// StatsPlaceholderScreen widget testleri.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/views/stats/stats_placeholder_screen.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const StatsPlaceholderScreen(),
      ),
    );
  }

  testWidgets('başlık ve açıklama görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('İstatistik'), findsOneWidget);
    expect(
      find.text('Haftalık uyum istatistiğin burada görünecek.'),
      findsOneWidget,
    );
  });

  testWidgets('içerik SafeArea içindedir', (tester) async {
    await pumpScreen(tester);

    expect(
      find.ancestor(
        of: find.text('Haftalık uyum istatistiğin burada görünecek.'),
        matching: find.byType(SafeArea),
      ),
      findsWidgets,
    );
  });
}