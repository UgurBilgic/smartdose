// test/viewmodels/stats_viewmodel_test.dart
//
// StatsViewModel testleri: yükleme, 7 günlük pencere, sayılar ve yüzde,
// bekleyen dozların dışlanması, plan başlangıcı, hata, gün değişimi, dispose.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/viewmodels/stats_viewmodel.dart';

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
  final List<({DateTime from, DateTime to})> rangeCalls = [];

  StreamController<List<DoseLog>> get current => controllers.last;

  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) {
    rangeCalls.add((from: from, to: to));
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

Schedule _schedule({DateTime? start}) => Schedule(
      id: 's1',
      medicationId: 'm1',
      times: const ['08:00'],
      daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
      startDate: start ?? DateTime(2026, 10, 1),
    );

DoseLog _log(DateTime at, DoseStatus status) => DoseLog(
      id: 'log-${at.millisecondsSinceEpoch}',
      scheduleId: 's1',
      medicationId: 'm1',
      scheduledAt: at,
      status: status,
      actedAt: at,
    );

void main() {
  late _FakeScheduleRepository schedules;
  late _FakeDoseLogRepository doseLogs;
  late StatsViewModel viewModel;
  late DateTime currentNow;

  setUp(() {
    // 19 Ekim 2026 pazartesi, öğlen. Pencere: 13-19 Ekim.
    currentNow = DateTime(2026, 10, 19, 12);
    schedules = _FakeScheduleRepository();
    doseLogs = _FakeDoseLogRepository();
    viewModel = StatsViewModel(
      scheduleRepository: schedules,
      doseLogRepository: doseLogs,
      uid: 'uid-1',
      now: () => currentNow,
    );
  });

  tearDown(() {
    viewModel.dispose();
    schedules.dispose();
    doseLogs.dispose();
  });

  /// İki akışa da veri verir ve yerleşmesini bekler.
  Future<void> loadAll({
    List<Schedule>? plans,
    List<DoseLog> logs = const [],
  }) async {
    schedules.current.add(plans ?? [_schedule()]);
    doseLogs.current.add(logs);
    await pumpEventQueue();
  }

  test('başlangıçta yükleniyor ve gün yok', () {
    expect(viewModel.status, StatsStatus.loading);
    expect(viewModel.days, isEmpty);
    expect(viewModel.adherencePercent, isNull);
  });

  test('iki akış da veri verene kadar yükleniyor', () async {
    schedules.current.add([_schedule()]);
    await pumpEventQueue();
    expect(viewModel.status, StatsStatus.loading);

    doseLogs.current.add(const []);
    await pumpEventQueue();
    expect(viewModel.status, StatsStatus.ready);
  });

  test('pencere eskiden yeniye 7 gündür, sonuncusu bugün', () async {
    await loadAll();

    expect(viewModel.days, hasLength(7));
    expect(viewModel.days.first.day, DateTime(2026, 10, 13));
    expect(viewModel.days.last.day, DateTime(2026, 10, 19));
    expect(doseLogs.rangeCalls.single.from, DateTime(2026, 10, 13));
    expect(doseLogs.rangeCalls.single.to, DateTime(2026, 10, 20));
  });

  test('sayılar ve uyum yüzdesi: kayıtsız geçmiş doz kaçırıldı sayılır',
      () async {
    await loadAll(
      logs: [
        _log(DateTime(2026, 10, 19, 8), DoseStatus.taken),
        _log(DateTime(2026, 10, 18, 8), DoseStatus.taken),
        _log(DateTime(2026, 10, 17, 8), DoseStatus.taken),
        _log(DateTime(2026, 10, 16, 8), DoseStatus.skipped),
      ],
    );

    expect(viewModel.takenTotal, 3);
    expect(viewModel.skippedTotal, 1);
    expect(viewModel.missedTotal, 3);
    expect(viewModel.resolvedTotal, 7);
    expect(viewModel.adherencePercent, 43);
    expect(viewModel.days.last.taken, 1);
    expect(viewModel.days.first.missed, 1);
  });

  test('bekleyen dozlar yüzdeye katılmaz', () async {
    currentNow = DateTime(2026, 10, 19, 7);

    await loadAll();

    expect(viewModel.days.last.pending, 1);
    expect(viewModel.days.last.resolved, 0);
    expect(viewModel.resolvedTotal, 6);
    expect(viewModel.adherencePercent, 0);
  });

  test('plan yoksa sonuçlanmış doz yoktur ve yüzde null olur', () async {
    await loadAll(plans: const []);

    expect(viewModel.status, StatsStatus.ready);
    expect(viewModel.resolvedTotal, 0);
    expect(viewModel.adherencePercent, isNull);
  });

  test('plan pencerenin ortasında başlıyorsa öncesinde doz yoktur', () async {
    await loadAll(plans: [_schedule(start: DateTime(2026, 10, 17))]);

    expect(viewModel.days.take(4).every((d) => d.total == 0), isTrue);
    expect(viewModel.days.skip(4).every((d) => d.missed == 1), isTrue);
  });

  test('akış hatası error yapar, retry yeniden yükler', () async {
    await loadAll();
    schedules.current.addError(Exception('okunamadı'));
    await pumpEventQueue();
    expect(viewModel.status, StatsStatus.error);
    expect(viewModel.days, isEmpty);

    viewModel.retry();
    expect(viewModel.status, StatsStatus.loading);
    expect(schedules.controllers, hasLength(2));

    await loadAll();
    expect(viewModel.status, StatsStatus.ready);
    expect(viewModel.days, hasLength(7));
  });

  test('gün değişince refresh kayıt akışını yeni pencereye bağlar', () async {
    await loadAll();
    expect(doseLogs.rangeCalls, hasLength(1));

    currentNow = DateTime(2026, 10, 20, 7);
    viewModel.refresh();

    expect(doseLogs.rangeCalls, hasLength(2));
    expect(doseLogs.rangeCalls.last.from, DateTime(2026, 10, 14));
    expect(doseLogs.rangeCalls.last.to, DateTime(2026, 10, 21));

    doseLogs.current.add(const []);
    await pumpEventQueue();
    expect(viewModel.days.last.day, DateTime(2026, 10, 20));
  });

  test('dispose akış dinlemelerini bırakır', () async {
    // setUp'taki ViewModel tearDown'da dispose edilir; burada ayrı bir tane
    // kurulur ki aynı nesne iki kez dispose edilmesin.
    final other = StatsViewModel(
      scheduleRepository: schedules,
      doseLogRepository: doseLogs,
      uid: 'uid-1',
      now: () => currentNow,
    );
    expect(schedules.current.hasListener, isTrue);
    expect(doseLogs.current.hasListener, isTrue);

    other.dispose();
    await pumpEventQueue();

    expect(schedules.current.hasListener, isFalse);
    expect(doseLogs.current.hasListener, isFalse);
  });
}