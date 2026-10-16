// test/views/common/splash_screen_test.dart
//
// SplashScreen widget testleri.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/views/common/splash_screen.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SplashScreen(),
      ),
    );
  }

  testWidgets('uygulama adını gösterir', (tester) async {
    await pumpScreen(tester);

    expect(find.text('SmartDose'), findsOneWidget);
  });

  testWidgets('yükleme göstergesi ekran okuyucu etiketi taşır',
      (tester) async {
    await pumpScreen(tester);

    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicator.semanticsLabel, 'Yükleniyor');
  });
}