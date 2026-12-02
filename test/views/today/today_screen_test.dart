// test/views/today/today_screen_test.dart
//
// TodayScreen widget testleri: boş durum, doz listesi, aldım / atla, kaçırılan
// doz, hata ve yeniden deneme, kayıt hatası uyarısı ve çıkış düğmesi.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/views/today/today_screen.dart';

/// Elle yazılmış sahte plan repository'si.
class _FakeScheduleRepository implements ScheduleRepository {
  final List<StreamController<List<Schedule>>> controllers = [];

  StreamController<List<Schedule>> get current => controllers.last;

  @override
  String newId(String uid) => 's-new';

  @override
  Stream<List<Schedule>> watchAll(String uid) {
    final controller = StreamController<List<Schedule>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> save(String uid, Schedule schedule) async {}

  @override
  Future<void> delete(String uid, String scheduleId) async {}

  @override
  Future<void> deleteForMedication(String uid, String medicationId) async {}

  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

/// Elle yazılmış sahte doz kaydı repository'si. Kaydedilen kayıt, gerçek
/// Firestore gibi akıştan yeniden yayılır.
class _FakeDoseLogRepository implements DoseLogRepository {
  final List<StreamController<List<DoseLog>>> controllers = [];
  final List<DoseLog> saved = [];
  List<DoseLog> _store = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  StreamController<List<DoseLog>> get current => controllers.last;

  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) {
    final controller = StreamController<List<DoseLog>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> save(String uid, DoseLog log) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    saved.add(log);
    _store = [..._store.where((l) => l.id != log.id), log];
    if (controllers.isNotEmpty) controllers.last.add(_store);
  }

  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

/// Elle yazılmış sahte ilaç repository'si.
class _FakeMedicationRepository implements MedicationRepository {
  final List<StreamController<List<Medication>>> controllers = [];

  StreamController<List<Medication>> get current => controllers.last;

  @override
  String newId(String uid) => 'med-new';

  @override
  Stream<List<Medication>> watchAll(String uid) {
    final controller = StreamController<List<Medication>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> save(String uid, Medication medication) async {}

  @override
  Future<void> delete(String uid, String medicationId) async {}

  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

void main() {
  final parol = Medication(
    id: 'm1',
    name: 'Parol',
    expiryDate: DateTime(2027, 3, 31),
    addedVia: MedicationSource.manual,
    createdAt: DateTime(2026, 10, 1, 9),
  );

  final dailyPlan = Schedule(
    id: 's1',
    medicationId: 'm1',
    times: const ['08:00', '20:00'],
    daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    startDate: DateTime(2026, 10, 1),
  );

  late _FakeScheduleRepository schedules;
  late _FakeDoseLogRepository doseLogs;
  late _FakeMedicationRepository medications;
  late DateTime currentNow;
  late int signOutCount;

  setUp(() {
    // 19 Ekim 2026 pazartesi, sabah 07:00.
    currentNow = DateTime(2026, 10, 19, 7);
    schedules = _FakeScheduleRepository();
    doseLogs = _FakeDoseLogRepository();
    medications = _FakeMedicationRepository();
    signOutCount = 0;
  });

  tearDown(() {
    schedules.dispose();
    doseLogs.dispose();
    medications.dispose();
  });

  /// Ekranı Türkçe yerelleştirme ve tema ile basar.
  Future<void> pumpScreen(
    WidgetTester tester, {
    bool withSignOut = true,
    bool readOnly = false,
    String? title,
    VoidCallback? onInviteCaregiver,
  }) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TodayScreen(
          scheduleRepository: schedules,
          doseLogRepository: doseLogs,
          medicationRepository: medications,
          uid: 'uid-1',
          now: () => currentNow,
          onSignOut: withSignOut ? () => signOutCount++ : null,
          readOnly: readOnly,
          title: title,
          onInviteCaregiver: onInviteCaregiver,
        ),
      ),
    );
  }

  /// Üç akışa da veri verir ve yerleşmesini bekler.
  Future<void> loadAll(WidgetTester tester, {List<Schedule>? plans}) async {
    schedules.current.add(plans ?? [dailyPlan]);
    doseLogs.current.add(const []);
    medications.current.add([parol]);
    await tester.pump();
  }

  testWidgets('plan yoksa boş durum görünür', (tester) async {
    await pumpScreen(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await loadAll(tester, plans: const []);

    expect(find.text('Bugün için planlanmış dozun yok.'), findsOneWidget);
    expect(
      find.text('İlaçlarım sekmesinden bir ilaca doz planı ekleyebilirsin.'),
      findsOneWidget,
    );
  });

  testWidgets('günün dozları saat, ilaç adı ve durumla listelenir',
      (tester) async {
    await pumpScreen(tester);
    await loadAll(tester);

    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('Parol'), findsNWidgets(2));
    expect(find.text('0/2 doz alındı'), findsOneWidget);
    expect(find.text('Bekliyor'), findsNWidgets(2));
    expect(find.text('Aldım'), findsNWidgets(2));
    expect(find.text('Atla'), findsNWidgets(2));
  });

  testWidgets('aldım dozu alındı yapar ve ilerlemeyi günceller',
      (tester) async {
    await pumpScreen(tester);
    await loadAll(tester);

    await tester.tap(find.text('Aldım').first);
    await tester.pumpAndSettle();

    expect(doseLogs.saved.single.status, DoseStatus.taken);
    expect(
      doseLogs.saved.single.id,
      DoseLogRepository.idFor('s1', DateTime(2026, 10, 19, 8)),
    );
    expect(find.text('Alındı'), findsOneWidget);
    expect(find.text('1/2 doz alındı'), findsOneWidget);
    expect(find.text('Aldım'), findsOneWidget);
  });

  testWidgets('atla dozu atlandı yapar', (tester) async {
    await pumpScreen(tester);
    await loadAll(tester);

    await tester.tap(find.text('Atla').first);
    await tester.pumpAndSettle();

    expect(doseLogs.saved.single.status, DoseStatus.skipped);
    expect(find.text('Atlandı'), findsOneWidget);
    expect(find.text('0/2 doz alındı'), findsOneWidget);
  });

  testWidgets('kaçırılan doz etiketlenir ve hâlâ işaretlenebilir',
      (tester) async {
    currentNow = DateTime(2026, 10, 19, 11);
    await pumpScreen(tester);
    await loadAll(tester);

    expect(find.text('Kaçırıldı'), findsOneWidget);
    expect(find.text('Bekliyor'), findsOneWidget);
    expect(find.text('Aldım'), findsNWidgets(2));
  });

  testWidgets('hata mesajı gösterilir, tekrar dene yeniden yükler',
      (tester) async {
    await pumpScreen(tester);
    schedules.current.addError(Exception('okunamadı'));
    await tester.pump();

    expect(
      find.text('Dozların yüklenemedi. Bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(schedules.controllers, hasLength(2));

    await loadAll(tester);
    expect(find.text('Parol'), findsNWidgets(2));
  });

  testWidgets('kayıt hatası uyarı gösterir', (tester) async {
    await pumpScreen(tester);
    await loadAll(tester);
    doseLogs.saveFailure = Exception('yazılamadı');

    await tester.tap(find.text('Aldım').first);
    await tester.pumpAndSettle();

    expect(find.text('İşlem kaydedilemedi. Tekrar dene.'), findsOneWidget);
    expect(find.text('0/2 doz alındı'), findsOneWidget);
  });

  testWidgets('çıkış düğmesi onSignOut\'u çağırır', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('Çıkış yap'));

    expect(signOutCount, 1);
  });

  testWidgets('onSignOut verilmezse çıkış düğmesi görünmez', (tester) async {
    await pumpScreen(tester, withSignOut: false);

    expect(find.byTooltip('Çıkış yap'), findsNothing);
  });

  testWidgets('salt okunur görünümde başlık hasta adı, düğmeler yok',
      (tester) async {
    currentNow = DateTime(2026, 10, 19, 11);
    await pumpScreen(tester, withSignOut: false, readOnly: true, title: 'Ayşe');
    await loadAll(tester);

    expect(find.text('Ayşe'), findsOneWidget);
    expect(find.text('Bugün'), findsNothing);
    expect(find.text('Kaçırıldı'), findsOneWidget);
    expect(find.text('Aldım'), findsNothing);
    expect(find.text('Atla'), findsNothing);
  });

  testWidgets('bakıcı davet düğmesi onInviteCaregiver\'ı çağırır',
      (tester) async {
    var inviteCount = 0;
    await pumpScreen(tester, onInviteCaregiver: () => inviteCount++);

    await tester.tap(find.byTooltip('Bakıcı davet et'));

    expect(inviteCount, 1);
  });
}
