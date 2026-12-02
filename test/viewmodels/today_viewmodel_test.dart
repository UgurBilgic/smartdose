// test/viewmodels/today_viewmodel_test.dart
//
// TodayViewModel testleri: yükleme, doz hesabı, aldım/atla kaydı, hata,
// zaman ve gün değişimi, dispose.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/viewmodels/today_viewmodel.dart';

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
  final List<({DateTime from, DateTime to})> rangeCalls = [];
  final List<DoseLog> saved = [];
  List<DoseLog> _store = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  StreamController<List<DoseLog>> get current => controllers.last;

  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) {
    rangeCalls.add((from: from, to: to));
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

Medication _medication(String id, String name) => Medication(
      id: id,
      name: name,
      expiryDate: DateTime(2027, 3, 31),
      addedVia: MedicationSource.manual,
      createdAt: DateTime(2026, 10, 1, 9),
    );

Schedule _schedule({String medicationId = 'm1'}) => Schedule(
      id: 's1',
      medicationId: medicationId,
      times: const ['08:00', '20:00'],
      daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
      startDate: DateTime(2026, 10, 1),
    );

void main() {
  late _FakeScheduleRepository schedules;
  late _FakeDoseLogRepository doseLogs;
  late _FakeMedicationRepository medications;
  late TodayViewModel viewModel;
  late DateTime currentNow;

  setUp(() {
    // 19 Ekim 2026 pazartesi, sabah 07:00.
    currentNow = DateTime(2026, 10, 19, 7);
    schedules = _FakeScheduleRepository();
    doseLogs = _FakeDoseLogRepository();
    medications = _FakeMedicationRepository();
    viewModel = TodayViewModel(
      scheduleRepository: schedules,
      doseLogRepository: doseLogs,
      medicationRepository: medications,
      uid: 'uid-1',
      now: () => currentNow,
    );
  });

  tearDown(() {
    viewModel.dispose();
    schedules.dispose();
    doseLogs.dispose();
    medications.dispose();
  });

  /// Üç akışa da veri verir ve yerleşmesini bekler.
  Future<void> loadAll({
    List<Schedule>? plans,
    List<Medication>? meds,
  }) async {
    schedules.current.add(plans ?? [_schedule()]);
    doseLogs.current.add(const []);
    medications.current.add(meds ?? [_medication('m1', 'Parol')]);
    await pumpEventQueue();
  }

  test('başlangıçta yükleniyor ve doz yok', () {
    expect(viewModel.status, TodayStatus.loading);
    expect(viewModel.doses, isEmpty);
  });

  test('üç akış da veri verene kadar yükleniyor', () async {
    schedules.current.add([_schedule()]);
    await pumpEventQueue();
    expect(viewModel.status, TodayStatus.loading);

    doseLogs.current.add(const []);
    await pumpEventQueue();
    expect(viewModel.status, TodayStatus.loading);

    medications.current.add([_medication('m1', 'Parol')]);
    await pumpEventQueue();
    expect(viewModel.status, TodayStatus.ready);
  });

  test('günün dozları ilaç adıyla ve sıralı gelir', () async {
    await loadAll();

    expect(viewModel.doses.map((d) => d.medicationName), ['Parol', 'Parol']);
    expect(
      viewModel.doses.map((d) => d.slot.scheduledAt.hour),
      [8, 20],
    );
    expect(viewModel.doses.every((d) => d.slot.isPending), isTrue);
    expect(viewModel.totalCount, 2);
    expect(viewModel.takenCount, 0);
  });

  test('ilacı silinmiş planın dozları gizlenir', () async {
    await loadAll(plans: [_schedule(medicationId: 'gone')]);

    expect(viewModel.status, TodayStatus.ready);
    expect(viewModel.doses, isEmpty);
  });

  test('aldım doğru kimlik ve durumla yazılır, doz alındı olur', () async {
    await loadAll();
    currentNow = DateTime(2026, 10, 19, 8, 5);

    await viewModel.take(viewModel.doses.first.slot);
    await pumpEventQueue();

    final log = doseLogs.saved.single;
    final at = DateTime(2026, 10, 19, 8);
    expect(log.id, DoseLogRepository.idFor('s1', at));
    expect(log.scheduledAt, at);
    expect(log.status, DoseStatus.taken);
    expect(log.actedAt, currentNow);
    expect(viewModel.doses.first.slot.status, DoseStatus.taken);
    expect(viewModel.takenCount, 1);
  });

  test('atla skipped kaydı yazar', () async {
    await loadAll();

    await viewModel.skip(viewModel.doses.first.slot);
    await pumpEventQueue();

    expect(doseLogs.saved.single.status, DoseStatus.skipped);
    expect(viewModel.doses.first.slot.status, DoseStatus.skipped);
    expect(viewModel.takenCount, 0);
  });

  test('kaçırılmış doz sonradan alındı işaretlenebilir', () async {
    await loadAll();
    currentNow = DateTime(2026, 10, 19, 23);
    viewModel.refresh();
    expect(viewModel.doses.first.slot.status, DoseStatus.missed);

    await viewModel.take(viewModel.doses.first.slot);
    await pumpEventQueue();

    expect(viewModel.doses.first.slot.status, DoseStatus.taken);
  });

  test('sonuçlanmış doz tekrar işaretlenmez', () async {
    await loadAll();

    await viewModel.take(viewModel.doses.first.slot);
    await pumpEventQueue();
    await viewModel.skip(viewModel.doses.first.slot);

    expect(doseLogs.saved, hasLength(1));
  });

  test('kayıt hatası actionFailed yapar, clearActionFailure temizler',
      () async {
    await loadAll();
    doseLogs.saveFailure = Exception('yazılamadı');

    await viewModel.take(viewModel.doses.first.slot);
    expect(viewModel.actionFailed, isTrue);

    viewModel.clearActionFailure();
    expect(viewModel.actionFailed, isFalse);
  });

  test('akış hatası error yapar, retry yeniden yükler', () async {
    await loadAll();
    schedules.current.addError(Exception('okunamadı'));
    await pumpEventQueue();
    expect(viewModel.status, TodayStatus.error);
    expect(viewModel.doses, isEmpty);

    viewModel.retry();
    expect(viewModel.status, TodayStatus.loading);
    expect(schedules.controllers, hasLength(2));

    await loadAll();
    expect(viewModel.status, TodayStatus.ready);
    expect(viewModel.doses, hasLength(2));
  });

  test('refresh zaman geçince bekleyen dozu kaçırıldı yapar', () async {
    await loadAll();
    currentNow = DateTime(2026, 10, 19, 11);

    viewModel.refresh();

    expect(viewModel.doses.first.slot.status, DoseStatus.missed);
    expect(viewModel.doses.last.slot.status, isNull);
  });

  test('gün değişince refresh kayıt akışını yeni güne bağlar', () async {
    await loadAll();
    expect(doseLogs.rangeCalls, hasLength(1));

    currentNow = DateTime(2026, 10, 20, 7);
    viewModel.refresh();

    expect(viewModel.day, DateTime(2026, 10, 20));
    expect(doseLogs.rangeCalls, hasLength(2));
    expect(doseLogs.rangeCalls.last.from, DateTime(2026, 10, 20));
    expect(doseLogs.rangeCalls.last.to, DateTime(2026, 10, 21));
    expect(
      viewModel.doses.map((d) => d.slot.scheduledAt.day).toSet(),
      {20},
    );
  });

  test('dispose akış dinlemelerini bırakır', () async {
    // setUp'taki ViewModel tearDown'da dispose edilir; burada ayrı bir tane
    // kurulur ki aynı nesne iki kez dispose edilmesin.
    final other = TodayViewModel(
      scheduleRepository: schedules,
      doseLogRepository: doseLogs,
      medicationRepository: medications,
      uid: 'uid-1',
      now: () => currentNow,
    );
    expect(schedules.current.hasListener, isTrue);
    expect(doseLogs.current.hasListener, isTrue);
    expect(medications.current.hasListener, isTrue);

    other.dispose();
    await pumpEventQueue();

    expect(schedules.current.hasListener, isFalse);
    expect(doseLogs.current.hasListener, isFalse);
    expect(medications.current.hasListener, isFalse);
  });
}