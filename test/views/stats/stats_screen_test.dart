// test/views/stats/stats_screen_test.dart
//
// StatsScreen widget testleri: boş durum, yüzde ve sayılar, gün satırları,
// hata ve yeniden deneme.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/views/stats/stats_screen.dart';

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

/// Elle yazılmış sahte doz kaydı repository'si.
class _FakeDoseLogRepository implements DoseLogRepository {
  final List<StreamController<List<DoseLog>>> controllers = [];

  StreamController<List<DoseLog>> get current => controllers.last;

  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) {
    final controller = StreamController<List<DoseLog>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> save(String uid, DoseLog log) async {}

  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

DoseLog _log(DateTime at, DoseStatus status) => DoseLog(
      id: 'log-${at.millisecondsSinceEpoch}',
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: status,
      actedAt: at,
    );

void main() {
  final dailyPlan = Schedule(
    id: 's1',
    medicationId: 'm1',
    times: const ['08:00'],
    daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    startDate: DateTime(2026, 10, 1),
  );

  late _FakeScheduleRepository schedules;
  late _FakeDoseLogRepository doseLogs;

  setUp(() {
    schedules = _FakeScheduleRepository();
    doseLogs = _FakeDoseLogRepository();
  });

  tearDown(() {
    schedules.dispose();
    doseLogs.dispose();
  });

  /// Ekranı Türkçe yerelleştirme ve tema ile basar. Şimdiki zaman 19 Ekim 2026
  /// pazartesi 12:00'dir (pencere 13-19 Ekim).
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
        home: StatsScreen(
          scheduleRepository: schedules,
          doseLogRepository: doseLogs,
          uid: 'uid-1',
          now: () => DateTime(2026, 10, 19, 12),
        ),
      ),
    );
  }

  /// İki akışa da veri verir ve yerleşmesini bekler.
  Future<void> loadAll(
    WidgetTester tester, {
    List<Schedule>? plans,
    List<DoseLog> logs = const [],
  }) async {
    schedules.current.add(plans ?? [dailyPlan]);
    doseLogs.current.add(logs);
    await tester.pump();
  }

  final weekLogs = [
    _log(DateTime(2026, 10, 19, 8), DoseStatus.taken),
    _log(DateTime(2026, 10, 18, 8), DoseStatus.taken),
    _log(DateTime(2026, 10, 17, 8), DoseStatus.taken),
    _log(DateTime(2026, 10, 16, 8), DoseStatus.skipped),
  ];

  testWidgets('plan yoksa boş durum görünür', (tester) async {
    await pumpScreen(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await loadAll(tester, plans: const []);

    expect(
      find.text('Haftalık uyum istatistiğin burada görünecek.'),
      findsOneWidget,
    );
    expect(
      find.text('Bir ilaca doz planı ekleyip dozlarını işaretlemeye başla.'),
      findsOneWidget,
    );
  });

  testWidgets('uyum yüzdesi ve doz sayıları gösterilir', (tester) async {
    await pumpScreen(tester);
    await loadAll(tester, logs: weekLogs);

    expect(find.text('Haftalık uyum'), findsOneWidget);
    expect(find.text('%43'), findsOneWidget);
    expect(find.text('Alındı'), findsOneWidget);
    expect(find.text('Atlandı'), findsOneWidget);
    expect(find.text('Kaçırıldı'), findsOneWidget);
    // Alınan 3, kaçırılan 3, atlanan 1.
    expect(find.text('3'), findsNWidgets(2));
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('son 7 gün satırları gün adı ve alınan/sonuçlanmış gösterir',
      (tester) async {
    await pumpScreen(tester);
    await loadAll(tester, logs: weekLogs);

    expect(find.text('Son 7 gün'), findsOneWidget);
    for (final label in ['Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz', 'Pzt']) {
      expect(find.text(label), findsOneWidget);
    }
    // 17-19 Ekim alındı; 13-16 Ekim atlandı ya da kaçırıldı.
    expect(find.text('1/1'), findsNWidgets(3));
    expect(find.text('0/1'), findsNWidgets(4));
  });

  testWidgets('hata mesajı gösterilir, tekrar dene yeniden yükler',
      (tester) async {
    await pumpScreen(tester);
    schedules.current.addError(Exception('okunamadı'));
    await tester.pump();

    expect(
      find.text('İstatistiğin yüklenemedi. Bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(schedules.controllers, hasLength(2));

    await loadAll(tester, logs: weekLogs);
    expect(find.text('%43'), findsOneWidget);
  });
}