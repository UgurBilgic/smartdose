// test/services/reminder_scheduler_test.dart
//
// ReminderScheduler testleri: izin isteği, veri tamamlanınca planlama, plan ve
// kayıt değişiklikleri, eşzamanlı değişikliklerin birleştirilmesi, gün
// değişimi, hata ve dispose.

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
import 'package:smartdose/services/notification_service.dart';
import 'package:smartdose/services/reminder_scheduler.dart';

import '../helpers/fake_notification_service.dart';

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

ReminderTexts _texts() => ReminderTexts(
      channelName: 'Kanal',
      channelDescription: 'Açıklama',
      title: 'Başlık',
      bodyFor: (name) => '$name zamanı',
    );

void main() {
  final dailyPlan = Schedule(
    id: 's1',
    medicationId: 'm1',
    times: const ['08:00', '20:00'],
    daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    startDate: DateTime(2026, 10, 1),
  );

  final parol = Medication(
    id: 'm1',
    name: 'Parol',
    expiryDate: DateTime(2027, 3, 31),
    addedVia: MedicationSource.manual,
    createdAt: DateTime(2026, 10, 1, 9),
  );

  late _FakeScheduleRepository schedules;
  late _FakeMedicationRepository medications;
  late _FakeDoseLogRepository doseLogs;
  late FakeNotificationService notifications;
  late ReminderScheduler scheduler;
  late DateTime currentNow;

  ReminderScheduler createScheduler() {
    return ReminderScheduler(
      scheduleRepository: schedules,
      medicationRepository: medications,
      doseLogRepository: doseLogs,
      notificationService: notifications,
      uid: 'uid-1',
      texts: _texts,
      now: () => currentNow,
    );
  }

  setUp(() {
    // 19 Ekim 2026 pazartesi, sabah 07:00.
    currentNow = DateTime(2026, 10, 19, 7);
    schedules = _FakeScheduleRepository();
    medications = _FakeMedicationRepository();
    doseLogs = _FakeDoseLogRepository();
    notifications = FakeNotificationService();
    scheduler = createScheduler()..start();
  });

  tearDown(() {
    scheduler.dispose();
    schedules.dispose();
    medications.dispose();
    doseLogs.dispose();
  });

  /// Üç akışa da veri verir ve yerleşmesini bekler.
  Future<void> emitAll() async {
    schedules.current.add([dailyPlan]);
    medications.current.add([parol]);
    doseLogs.current.add(const []);
    await pumpEventQueue();
  }

  test('başlayınca izin ister, veri gelmeden planlama yapmaz', () async {
    await pumpEventQueue();

    expect(notifications.permissionRequests, 1);
    expect(notifications.replaced, isEmpty);
  });

  test('üç akış da veri verince hatırlatmalar planlanır', () async {
    await emitAll();

    expect(notifications.replaced, hasLength(1));
    final reminders = notifications.replaced.single;
    expect(reminders, hasLength(14));
    expect(reminders.first.medicationName, 'Parol');
    expect(reminders.first.scheduledAt, DateTime(2026, 10, 19, 8));
    expect(notifications.textsUsed.single.title, 'Başlık');
    expect(notifications.textsUsed.single.bodyFor('Parol'), 'Parol zamanı');
  });

  test('akışlardan biri eksikken planlama yapılmaz', () async {
    schedules.current.add([dailyPlan]);
    medications.current.add([parol]);
    await pumpEventQueue();

    expect(notifications.replaced, isEmpty);
  });

  test('plan değişince hatırlatmalar yeniden hesaplanır', () async {
    await emitAll();

    schedules.current.add(const []);
    await pumpEventQueue();

    expect(notifications.replaced, hasLength(2));
    expect(notifications.replaced.last, isEmpty);
  });

  test('bugün alınan doz hatırlatmadan çıkar', () async {
    await emitAll();

    final at = DateTime(2026, 10, 19, 8);
    doseLogs.current.add([
      DoseLog(
        id: 'log-1',
        scheduleId: 's1',
        medicationId: 'm1',
        scheduledAt: at,
        status: DoseStatus.taken,
        actedAt: at,
      ),
    ]);
    await pumpEventQueue();

    expect(notifications.replaced.last, hasLength(13));
    expect(
      notifications.replaced.last.first.scheduledAt,
      DateTime(2026, 10, 19, 20),
    );
  });

  test('güncelleme sürerken gelen değişiklikler tek ek güncellemede birleşir',
      () async {
    notifications.replaceGate = Completer<void>();
    await emitAll();
    expect(notifications.replaced, hasLength(1));

    schedules.current.add([dailyPlan]);
    medications.current.add([parol]);
    await pumpEventQueue();
    expect(notifications.replaced, hasLength(1));

    notifications.replaceGate!.complete();
    await pumpEventQueue();

    expect(notifications.replaced, hasLength(2));
  });

  test('gün değişince refresh kayıt akışını yeniler ve yeniden planlar',
      () async {
    await emitAll();
    expect(doseLogs.rangeCalls, hasLength(1));
    expect(doseLogs.rangeCalls.single.from, DateTime(2026, 10, 19));
    expect(doseLogs.rangeCalls.single.to, DateTime(2026, 10, 20));

    currentNow = DateTime(2026, 10, 20, 7);
    scheduler.refresh();
    expect(doseLogs.rangeCalls, hasLength(2));
    expect(doseLogs.rangeCalls.last.from, DateTime(2026, 10, 20));

    doseLogs.current.add(const []);
    await pumpEventQueue();

    expect(notifications.replaced, hasLength(2));
    expect(
      notifications.replaced.last.first.scheduledAt,
      DateTime(2026, 10, 20, 8),
    );
  });

  test('planlama hatası uygulamayı durdurmaz, sonraki değişiklik denenir',
      () async {
    notifications.replaceFailure = Exception('planlanamadı');
    await emitAll();
    expect(notifications.replaced, hasLength(1));

    notifications.replaceFailure = null;
    schedules.current.add([dailyPlan]);
    await pumpEventQueue();

    expect(notifications.replaced, hasLength(2));
  });

  test('dispose akış dinlemelerini bırakır', () async {
    // setUp'taki zamanlayıcı tearDown'da dispose edilir; burada ayrı bir tane
    // kurulur ki aynı nesne iki kez dispose edilmesin.
    final other = createScheduler()..start();
    expect(schedules.current.hasListener, isTrue);
    expect(medications.current.hasListener, isTrue);
    expect(doseLogs.current.hasListener, isTrue);

    other.dispose();
    await pumpEventQueue();

    expect(schedules.current.hasListener, isFalse);
    expect(medications.current.hasListener, isFalse);
    expect(doseLogs.current.hasListener, isFalse);
  });
}