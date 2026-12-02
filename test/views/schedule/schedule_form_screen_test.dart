// test/views/schedule/schedule_form_screen_test.dart
//
// ScheduleFormScreen widget testleri: başlangıç durumu, saat ekleme ve
// kaldırma, tekrarlı saat uyarısı, doğrulama hataları, tarih seçimi, kayıt,
// hata ve meşgul durum.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/views/schedule/schedule_form_screen.dart';

/// Elle yazılmış sahte plan repository'si.
class _FakeScheduleRepository implements ScheduleRepository {
  final List<Schedule> saved = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  /// Doluysa save, kaydettikten sonra bu completer tamamlanana kadar bekler.
  Completer<void>? saveGate;

  @override
  String newId(String uid) => 's-1';

  @override
  Stream<List<Schedule>> watchAll(String uid) => Stream.value(const []);

  @override
  Future<void> save(String uid, Schedule schedule) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    saved.add(schedule);
    final gate = saveGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> delete(String uid, String scheduleId) async {}

  @override
  Future<void> deleteForMedication(String uid, String medicationId) async {}
}

void main() {
  // 19 Ekim 2026 pazartesi.
  final now = DateTime(2026, 10, 19, 9);
  const dayLabels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  late _FakeScheduleRepository repository;
  bool? popResult;

  setUp(() {
    repository = _FakeScheduleRepository();
    popResult = null;
  });

  /// Formu bir önceki ekranın üstüne iter; kapanış sonucu [popResult]'a düşer.
  Future<void> openForm(WidgetTester tester) async {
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
                      builder: (_) => ScheduleFormScreen(
                        repository: repository,
                        uid: 'uid-1',
                        medicationId: 'm1',
                        medicationName: 'Parol',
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

  /// "Saat ekle" ile varsayılan saati (08:00) ekler.
  Future<void> addDefaultTime(WidgetTester tester) async {
    await tester.tap(find.text('Saat ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
  }

  testWidgets('başlangıç: ilaç adı, her gün seçili, hata yok', (tester) async {
    await openForm(tester);

    expect(find.text('Doz planı'), findsOneWidget);
    expect(find.text('Parol'), findsOneWidget);
    for (final label in dayLabels) {
      final chip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, label),
      );
      expect(chip.selected, isTrue);
    }
    expect(find.text('19.10.2026'), findsOneWidget);
    expect(find.text('En az bir doz saati ekle.'), findsNothing);
  });

  testWidgets('saat yoksa kayıt yapılmaz ve hata gösterilir', (tester) async {
    await openForm(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('En az bir doz saati ekle.'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('saat seçici ile eklenen saat listede görünür', (tester) async {
    await openForm(tester);

    await addDefaultTime(tester);

    expect(find.widgetWithText(Chip, '08:00'), findsOneWidget);
  });

  testWidgets('aynı saat ikinci kez eklenirse uyarı gösterilir',
      (tester) async {
    await openForm(tester);

    await addDefaultTime(tester);
    await addDefaultTime(tester);

    expect(find.widgetWithText(Chip, '08:00'), findsOneWidget);
    expect(find.text('Bu saat zaten ekli.'), findsOneWidget);
  });

  testWidgets('saat kaldırma düğmesi saati listeden çıkarır', (tester) async {
    await openForm(tester);
    await addDefaultTime(tester);

    await tester.tap(find.byTooltip('Saati kaldır'));
    await tester.pump();

    expect(find.widgetWithText(Chip, '08:00'), findsNothing);
  });

  testWidgets('hiç gün seçilmezse gün hatası gösterilir', (tester) async {
    await openForm(tester);

    for (final label in dayLabels) {
      await tester.tap(find.widgetWithText(FilterChip, label));
      await tester.pump();
    }
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.text('En az bir gün seç.'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('bitiş tarihi seçilir ve temizlenir', (tester) async {
    await openForm(tester);

    await tester.tap(find.byKey(const Key('endDateField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    // Başlangıç ve bitiş aynı gün: tarih iki kez görünür.
    expect(find.text('19.10.2026'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Bitiş tarihini temizle'));
    await tester.pump();

    expect(find.text('19.10.2026'), findsOneWidget);
  });

  testWidgets('geçerli form planı yazar ve true ile kapanır', (tester) async {
    await openForm(tester);

    await addDefaultTime(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'Cmt'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Paz'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'tok karnına');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(
      repository.saved.single,
      Schedule(
        id: 's-1',
        medicationId: 'm1',
        times: const ['08:00'],
        daysOfWeek: const [1, 2, 3, 4, 5],
        startDate: DateTime(2026, 10, 19),
        doseNote: 'tok karnına',
      ),
    );
    expect(find.byType(ScheduleFormScreen), findsNothing);
    expect(popResult, isTrue);
  });

  testWidgets('kayıt hatası uyarı gösterir ve ekran açık kalır',
      (tester) async {
    await openForm(tester);
    await addDefaultTime(tester);
    repository.saveFailure = Exception('yazılamadı');

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Plan kaydedilemedi. Tekrar dene.'), findsOneWidget);
    expect(find.byType(ScheduleFormScreen), findsOneWidget);
    expect(popResult, isNull);
  });

  testWidgets('kayıt sürerken buton devre dışı kalır', (tester) async {
    await openForm(tester);
    await addDefaultTime(tester);
    repository.saveGate = Completer<void>();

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
}