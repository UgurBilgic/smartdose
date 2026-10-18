// test/views/scan/scan_screen_test.dart
//
// ScanScreen widget testleri: metinler, geçerli ve geçersiz kod, kamera hatası
// ve "tekrar dene", onScanned sürerken okumaların yok sayılması.
//
// Gerçek kamera yerine sahte bir tarayıcı takılır.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/core/utils/gs1_parser.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/views/scan/scan_screen.dart';

void main() {
  const gtin = '08690000000012';
  const validCode = '01${gtin}17270331';
  const otherValidCode = '01${gtin}10AB123';
  const invalidCode = 'bu-bir-karekod-degil';

  const fakeScannerKey = Key('fake-scanner');

  late ValueChanged<String> emitCode;
  late VoidCallback emitError;
  late List<Gs1Data> scanned;
  Completer<void>? scanGate;

  setUp(() {
    scanned = [];
    scanGate = null;
  });

  /// Ekranı sahte tarayıcıyla basar; callback'leri test değişkenlerine alır.
  Future<void> pumpScreen(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScanScreen(
          onScanned: (data) async {
            scanned.add(data);
            final gate = scanGate;
            if (gate != null) await gate.future;
          },
          scannerBuilder: (context, onCode, onError) {
            emitCode = onCode;
            emitError = onError;
            return const SizedBox.expand(key: fakeScannerKey);
          },
        ),
      ),
    );
  }

  testWidgets('başlık, yönlendirme metni ve tarayıcı görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Karekodu tara'), findsOneWidget);
    expect(find.text('Karekodu çerçevenin içine getir.'), findsOneWidget);
    expect(find.byKey(fakeScannerKey), findsOneWidget);
  });

  testWidgets('geçerli kod onScanned\'ı çözülmüş veriyle çağırır',
      (tester) async {
    await pumpScreen(tester);

    emitCode(validCode);
    await tester.pump();

    expect(scanned, hasLength(1));
    expect(scanned.single.gtin, gtin);
    expect(scanned.single.expiryDate, DateTime(2027, 3, 31));
  });

  testWidgets('geçersiz kod uyarı gösterir ve onScanned çağrılmaz',
      (tester) async {
    await pumpScreen(tester);

    emitCode(invalidCode);
    await tester.pump();

    expect(
      find.text('Bu bir ilaç karekodu değil. Başka bir kod dene.'),
      findsOneWidget,
    );
    expect(scanned, isEmpty);
  });

  testWidgets('kamera hatası açıklama gösterir, tekrar dene tarayıcıyı döndürür',
      (tester) async {
    await pumpScreen(tester);

    emitError();
    await tester.pump();

    expect(
      find.text('Kamera açılamadı. Kamera iznini kontrol edip tekrar dene.'),
      findsOneWidget,
    );
    expect(find.byKey(fakeScannerKey), findsNothing);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();

    expect(find.byKey(fakeScannerKey), findsOneWidget);
  });

  testWidgets('onScanned sürerken okumalar yok sayılır, bitince tarama sürer',
      (tester) async {
    scanGate = Completer<void>();
    await pumpScreen(tester);

    emitCode(validCode);
    await tester.pump();
    emitCode(otherValidCode);
    await tester.pump();
    expect(scanned, hasLength(1));

    scanGate!.complete();
    await tester.pump();
    scanGate = null;

    emitCode(otherValidCode);
    await tester.pump();
    expect(scanned, hasLength(2));
    expect(scanned.last.batchNumber, 'AB123');
  });
}