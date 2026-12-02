// test/views/medications/medication_form_screen_test.dart
//
// MedicationFormScreen widget testleri: elle ve karekodlu form, doğrulama,
// tarih seçimi, kayıt, hata ve meşgul durum.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/core/utils/gs1_parser.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/drug_info.dart';
import 'package:smartdose/repositories/drug_catalog_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/views/medications/medication_form_screen.dart';

import '../../helpers/fake_repositories.dart';

/// Elle yazılmış sahte ilaç repository'si.
class _FakeMedicationRepository implements MedicationRepository {
  final List<Medication> saved = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  /// Doluysa save, kaydettikten sonra bu completer tamamlanana kadar bekler.
  Completer<void>? saveGate;

  int _idCounter = 0;

  @override
  String newId(String uid) => 'med-${++_idCounter}';

  @override
  Stream<List<Medication>> watchAll(String uid) => Stream.value(const []);

  @override
  Future<void> save(String uid, Medication medication) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    saved.add(medication);
    final gate = saveGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> delete(String uid, String medicationId) async {}
}

void main() {
  const gtin = '08690000000012';
  final now = DateTime(2026, 10, 18, 9);
  final scanData = Gs1Data(
    gtin: gtin,
    serialNumber: 'SN001',
    batchNumber: 'AB123',
    expiryDate: DateTime(2027, 3, 31),
  );

  late _FakeMedicationRepository repository;
  bool? popResult;

  setUp(() {
    repository = _FakeMedicationRepository();
    popResult = null;
  });

  /// Formu bir önceki ekranın üstüne iter; kapanış sonucu [popResult]'a düşer.
  Future<void> openForm(
    WidgetTester tester, {
    Gs1Data? scan,
    DrugCatalogRepository? catalog,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  popResult = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => MedicationFormScreen(
                        repository: repository,
                        uid: 'uid-1',
                        scanData: scan,
                        drugCatalog: catalog,
                        now: () => now,
                      ),
                    ),
                  );
                },
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
  }

  testWidgets('elle ekleme: karekod kartı yok, boş form iki hata gösterir',
      (tester) async {
    await openForm(tester);

    expect(find.text('İlaç bilgileri'), findsOneWidget);
    expect(find.text('Karekoddan okunanlar'), findsNothing);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('Bu alan boş bırakılamaz.'), findsNWidgets(2));
    expect(repository.saved, isEmpty);
  });

  testWidgets('karekodlu: okunan bilgiler gösterilir, tarih önceden dolu gelir',
      (tester) async {
    await openForm(tester, scan: scanData);

    expect(find.text('Karekoddan okunanlar'), findsOneWidget);
    expect(find.text(gtin), findsOneWidget);
    expect(find.text('SN001'), findsOneWidget);
    expect(find.text('AB123'), findsOneWidget);
    expect(find.text('31.03.2027'), findsOneWidget);
  });

  testWidgets('karekodlu kayıt: ilaç yazılır ve ekran true ile kapanır',
      (tester) async {
    await openForm(tester, scan: scanData);

    await tester.enterText(find.byType(TextFormField).at(0), 'Parol');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final medication = repository.saved.single;
    expect(medication.name, 'Parol');
    expect(medication.gtin, gtin);
    expect(medication.expiryDate, DateTime(2027, 3, 31));
    expect(medication.addedVia, MedicationSource.scan);
    expect(find.byType(MedicationFormScreen), findsNothing);
    expect(popResult, isTrue);
  });

  testWidgets('elle kayıt: tarih seçiciden seçilen gün kaydedilir',
      (tester) async {
    await openForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Aspirin');
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final medication = repository.saved.single;
    expect(medication.name, 'Aspirin');
    expect(medication.expiryDate, DateTime(2026, 10, 18));
    expect(medication.addedVia, MedicationSource.manual);
    expect(popResult, isTrue);
  });

  testWidgets('kayıt hatası uyarı gösterir ve ekran açık kalır',
      (tester) async {
    await openForm(tester, scan: scanData);
    repository.saveFailure = Exception('yazılamadı');

    await tester.enterText(find.byType(TextFormField).at(0), 'Parol');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('İlaç kaydedilemedi. Tekrar dene.'), findsOneWidget);
    expect(find.byType(MedicationFormScreen), findsOneWidget);
    expect(popResult, isNull);
  });

  testWidgets('kayıt sürerken buton devre dışı kalır', (tester) async {
    await openForm(tester, scan: scanData);
    repository.saveGate = Completer<void>();

    await tester.enterText(find.byType(TextFormField).at(0), 'Parol');
    await tester.tap(find.byType(FilledButton));
    // İlerleme göstergesi sonsuz animasyon yaptığı için pumpAndSettle yok.
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(popResult, isTrue);
  });

  testWidgets('katalogda bulunan ilaç adı ve etken maddesi forma yazılır',
      (tester) async {
    final catalog = FakeDrugCatalogRepository()
      ..items[gtin] = const DrugInfo(
        name: 'PAROL 500 MG 20 TABLET',
        activeIngredient: 'PARASETAMOL',
      );
    await openForm(tester, scan: scanData, catalog: catalog);

    expect(find.text('PAROL 500 MG 20 TABLET'), findsOneWidget);
    expect(find.text('PARASETAMOL'), findsOneWidget);
    expect(
      find.text('Ad ve etken madde TİTCK ilaç listesinden dolduruldu. '
          'Kontrol et, gerekirse düzelt.'),
      findsOneWidget,
    );

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(repository.saved.single.name, 'PAROL 500 MG 20 TABLET');
    expect(repository.saved.single.activeIngredient, 'PARASETAMOL');
  });

  testWidgets('katalogda olmayan ilaç için bilgi gösterilir, ad boş kalır',
      (tester) async {
    await openForm(tester, scan: scanData, catalog: FakeDrugCatalogRepository());

    expect(
      find.text('Bu ilaç listede bulunamadı; adını kutudan yazabilirsin.'),
      findsOneWidget,
    );
    final name = tester.widget<TextFormField>(find.byType(TextFormField).at(0));
    expect(name.controller!.text, isEmpty);
  });
}
