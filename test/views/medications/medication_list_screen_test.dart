// test/views/medications/medication_list_screen_test.dart
//
// MedicationListScreen widget testleri: yükleme ve boş durum, SKT durumları,
// hata ve yeniden deneme, silme (onay, vazgeç, hata), elle ekleme, karekodla
// ekleme ve doz planı ekleme akışları.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/views/medications/medication_list_screen.dart';

import '../../helpers/fake_repositories.dart';

/// Elle yazılmış sahte ilaç repository'si. Her watchAll çağrısı yeni bir
/// akış açar; kaydedilen ilaç listeye eklenip akıştan yayılır.
class _FakeMedicationRepository implements MedicationRepository {
  final List<StreamController<List<Medication>>> controllers = [];
  List<Medication> items = [];
  final List<Medication> saved = [];
  final List<String> deleted = [];

  /// Doluysa delete bu hatayı fırlatır.
  Exception? deleteFailure;

  int _idCounter = 0;

  /// Son açılan akış.
  StreamController<List<Medication>> get current => controllers.last;

  /// Listeyi değiştirip akıştan yayar.
  void emit(List<Medication> list) {
    items = list;
    current.add(list);
  }

  @override
  String newId(String uid) => 'med-${++_idCounter}';

  @override
  Stream<List<Medication>> watchAll(String uid) {
    final controller = StreamController<List<Medication>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> save(String uid, Medication medication) async {
    saved.add(medication);
    emit([...items, medication]);
  }

  @override
  Future<void> delete(String uid, String medicationId) async {
    final failure = deleteFailure;
    if (failure != null) throw failure;
    deleted.add(medicationId);
  }

  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

Medication _medication(String id, String name, DateTime expiry) => Medication(
      id: id,
      name: name,
      expiryDate: expiry,
      addedVia: MedicationSource.manual,
      createdAt: DateTime(2026, 10, 18, 9),
    );

void main() {
  const gtin = '08690000000012';
  const validCode = '01${gtin}17270331';
  final now = DateTime(2026, 10, 18, 9);

  late _FakeMedicationRepository repository;
  late FakeScheduleRepository scheduleRepository;
  late ValueChanged<String> emitCode;

  setUp(() {
    repository = _FakeMedicationRepository();
    scheduleRepository = FakeScheduleRepository();
  });
  tearDown(() => repository.dispose());

  /// Ekranı sahte kamera ve sabit saatle basar.
  Future<void> pumpScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MedicationListScreen(
          repository: repository,
          scheduleRepository: scheduleRepository,
          uid: 'uid-1',
          now: () => now,
          scannerBuilder: (context, onCode, onError) {
            emitCode = onCode;
            return const SizedBox.expand();
          },
        ),
      ),
    );
  }

  testWidgets('önce yükleniyor, liste boşsa boş durum görünür', (tester) async {
    await pumpScreen(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.emit(const []);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Henüz ilaç eklemedin.'), findsOneWidget);
    expect(find.text('Karekodla ya da elle ekleyerek başla.'), findsOneWidget);
  });

  testWidgets('ilaçlar SKT ve duruma göre gösterilir', (tester) async {
    await pumpScreen(tester);

    repository.emit([
      _medication('a', 'Eski İlaç', DateTime(2026, 9, 30)),
      _medication('b', 'Yakın İlaç', DateTime(2026, 11, 10)),
      _medication('c', 'Uzak İlaç', DateTime(2027, 3, 31)),
    ]);
    await tester.pump();

    expect(find.text('Eski İlaç'), findsOneWidget);
    expect(find.text('SKT: 30.09.2026'), findsOneWidget);
    expect(find.text('SKT: 10.11.2026'), findsOneWidget);
    expect(find.text('SKT: 31.03.2027'), findsOneWidget);
    expect(find.text('SKT geçti'), findsOneWidget);
    expect(find.text('SKT yaklaşıyor'), findsOneWidget);
  });

  testWidgets('hata mesajı gösterilir, tekrar dene listeyi yükler',
      (tester) async {
    await pumpScreen(tester);

    repository.current.addError(Exception('okunamadı'));
    await tester.pump();
    expect(
      find.text(
        'İlaçların yüklenemedi. Bağlantını kontrol edip tekrar dene.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    await tester.pump();
    expect(repository.controllers, hasLength(2));

    repository.emit([_medication('a', 'Parol', DateTime(2027, 3, 31))]);
    await tester.pump();

    expect(find.text('Parol'), findsOneWidget);
  });

  testWidgets('silme: vazgeç silmez, onay siler', (tester) async {
    await pumpScreen(tester);
    repository.emit([_medication('a', 'Parol', DateTime(2027, 3, 31))]);
    await tester.pump();

    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('İlacı sil?'), findsOneWidget);
    expect(find.text('Parol listeden silinecek.'), findsOneWidget);

    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(repository.deleted, isEmpty);

    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();

    expect(repository.deleted, ['a']);
  });

  testWidgets('silme hatası uyarı gösterir', (tester) async {
    await pumpScreen(tester);
    repository.emit([_medication('a', 'Parol', DateTime(2027, 3, 31))]);
    await tester.pump();
    repository.deleteFailure = Exception('silinemedi');

    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();

    expect(find.text('İlaç silinemedi. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('elle ekleme: form açılır, kayıttan sonra ilaç listede görünür',
      (tester) async {
    await pumpScreen(tester);
    repository.emit(const []);
    await tester.pump();

    await tester.tap(find.byTooltip('Elle ekle'));
    await tester.pumpAndSettle();
    expect(find.text('İlaç bilgileri'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Aspirin');
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('İlaç bilgileri'), findsNothing);
    expect(repository.saved.single.name, 'Aspirin');
    expect(find.text('Aspirin'), findsOneWidget);
  });

  testWidgets('karekodla ekleme: tarama, onay, kayıt ve listeye dönüş',
      (tester) async {
    await pumpScreen(tester);
    repository.emit(const []);
    await tester.pump();

    await tester.tap(find.text('Karekodla ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Karekodu çerçevenin içine getir.'), findsOneWidget);

    emitCode(validCode);
    await tester.pumpAndSettle();
    expect(find.text('Karekoddan okunanlar'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Parol');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Karekoddan okunanlar'), findsNothing);
    expect(find.text('Karekodu çerçevenin içine getir.'), findsNothing);
    expect(repository.saved.single.gtin, gtin);
    expect(find.text('Parol'), findsOneWidget);
  });

  testWidgets('doz planı ekle: form açılır, plan ilaç kimliğiyle kaydedilir',
      (tester) async {
    await pumpScreen(tester);
    repository.emit([_medication('a', 'Parol', DateTime(2027, 3, 31))]);
    await tester.pump();

    await tester.tap(find.byTooltip('Doz planı ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Doz planı'), findsOneWidget);

    await tester.tap(find.text('Saat ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(scheduleRepository.saved.single.medicationId, 'a');
    expect(scheduleRepository.saved.single.times, ['08:00']);
    expect(find.text('Doz planı'), findsNothing);
  });

  testWidgets('etkileşim yoksa uyarı kartı görünmez', (tester) async {
    await pumpScreen(tester);
    repository.emit([_medication('a', 'Parol', DateTime(2027, 3, 31))]);
    await tester.pump();

    expect(find.text('1 olası ilaç etkileşimi var'), findsNothing);
  });

  testWidgets('etkileşim uyarısı ve ayrıntı sayfası gösterilir',
      (tester) async {
    await pumpScreen(tester);
    repository.emit([
      _medication('a', 'Aspirin', DateTime(2027, 3, 31)),
      _medication('b', 'Varfarin', DateTime(2027, 3, 31)),
    ]);
    await tester.pump();

    expect(find.text('1 olası ilaç etkileşimi var'), findsOneWidget);

    await tester.tap(find.text('1 olası ilaç etkileşimi var'));
    await tester.pumpAndSettle();

    expect(find.text('Olası ilaç etkileşimleri'), findsOneWidget);
    expect(find.text('Aspirin + Varfarin'), findsOneWidget);
    expect(find.text('Ciddi'), findsOneWidget);
    expect(
      find.text('Birlikte kullanım kanama riskini belirgin şekilde artırır.'),
      findsOneWidget,
    );
    expect(find.textContaining('tıbbi tavsiye değildir'), findsOneWidget);
  });
}
