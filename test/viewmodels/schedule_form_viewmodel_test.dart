// test/viewmodels/schedule_form_viewmodel_test.dart
//
// ScheduleFormViewModel testleri: saat ve gün yönetimi, doğrulama, kayıt,
// hata ve yeniden deneme, tekrarlı çağrıların yok sayılması.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/schedule_repository.dart';
import 'package:smartdose/viewmodels/schedule_form_viewmodel.dart';

/// Elle yazılmış sahte plan repository'si.
class _FakeScheduleRepository implements ScheduleRepository {
  final List<Schedule> saved = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  /// Doluysa save, planı kaydettikten sonra bu completer tamamlanana kadar
  /// bekler.
  Completer<void>? saveGate;

  int _idCounter = 0;

  @override
  String newId(String uid) => 's-${++_idCounter}';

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
  late _FakeScheduleRepository repository;
  late ScheduleFormViewModel viewModel;

  setUp(() {
    repository = _FakeScheduleRepository();
    viewModel = ScheduleFormViewModel(
      repository: repository,
      uid: 'uid-1',
      medicationId: 'm1',
      // 19 Ekim 2026 pazartesi.
      now: () => DateTime(2026, 10, 19, 9, 30),
    );
    addTearDown(viewModel.dispose);
  });

  test('başlangıç durumu: saat yok, her gün, bugün, süresiz, idle', () {
    expect(viewModel.times, isEmpty);
    expect(viewModel.days, [1, 2, 3, 4, 5, 6, 7]);
    expect(viewModel.startDate, DateTime(2026, 10, 19));
    expect(viewModel.endDate, isNull);
    expect(viewModel.status, ScheduleSaveStatus.idle);
    expect(viewModel.visibleErrors, isEmpty);
  });

  test('addTime iki haneli biçimler ve sıralı tutar', () {
    expect(viewModel.addTime(20, 0), isTrue);
    expect(viewModel.addTime(8, 5), isTrue);

    expect(viewModel.times, ['08:05', '20:00']);
  });

  test('aynı saat ikinci kez eklenmez', () {
    viewModel.addTime(8, 0);

    expect(viewModel.addTime(8, 0), isFalse);
    expect(viewModel.times, ['08:00']);
  });

  test('geçersiz saat ArgumentError fırlatır', () {
    expect(() => viewModel.addTime(24, 0), throwsArgumentError);
    expect(() => viewModel.addTime(8, 60), throwsArgumentError);
    expect(() => viewModel.addTime(-1, 0), throwsArgumentError);
  });

  test('removeTime saati kaldırır', () {
    viewModel
      ..addTime(8, 0)
      ..addTime(20, 0)
      ..removeTime('08:00');

    expect(viewModel.times, ['20:00']);
  });

  test('toggleDay günü çıkarır ve geri ekler, liste sıralı kalır', () {
    viewModel.toggleDay(3);
    expect(viewModel.days, [1, 2, 4, 5, 6, 7]);

    viewModel.toggleDay(3);
    expect(viewModel.days, [1, 2, 3, 4, 5, 6, 7]);
  });

  test('geçersiz gün ArgumentError fırlatır', () {
    expect(() => viewModel.toggleDay(0), throwsArgumentError);
    expect(() => viewModel.toggleDay(8), throwsArgumentError);
  });

  test('saat yoksa kayıt yapılmaz; hata yalnızca denemeden sonra görünür',
      () async {
    expect(viewModel.errors, {ScheduleFormError.timesRequired});
    expect(viewModel.visibleErrors, isEmpty);

    await viewModel.save();

    expect(viewModel.visibleErrors, {ScheduleFormError.timesRequired});
    expect(repository.saved, isEmpty);
    expect(viewModel.status, ScheduleSaveStatus.idle);
  });

  test('gün seçilmediyse daysRequired hatası verir', () async {
    viewModel.addTime(8, 0);
    for (var day = 1; day <= 7; day++) {
      viewModel.toggleDay(day);
    }

    await viewModel.save();

    expect(viewModel.visibleErrors, {ScheduleFormError.daysRequired});
    expect(repository.saved, isEmpty);
  });

  test('bitiş başlangıçtan önceyse hata verir, aynı gün serbesttir',
      () async {
    viewModel
      ..addTime(8, 0)
      ..setStartDate(DateTime(2026, 10, 19))
      ..setEndDate(DateTime(2026, 10, 18));

    await viewModel.save();
    expect(viewModel.visibleErrors, {ScheduleFormError.endBeforeStart});
    expect(repository.saved, isEmpty);

    viewModel.setEndDate(DateTime(2026, 10, 19));
    expect(viewModel.visibleErrors, isEmpty);

    await viewModel.save();
    expect(repository.saved, hasLength(1));
  });

  test('geçerli form doğru alanlarla Schedule yazar', () async {
    viewModel
      ..addTime(20, 0)
      ..addTime(8, 0)
      ..toggleDay(6)
      ..toggleDay(7)
      ..setEndDate(DateTime(2026, 12, 31));

    await viewModel.save(doseNote: '  tok karnına ');

    expect(viewModel.status, ScheduleSaveStatus.saved);
    expect(
      repository.saved.single,
      Schedule(
        id: 's-1',
        medicationId: 'm1',
        times: const ['08:00', '20:00'],
        daysOfWeek: const [1, 2, 3, 4, 5],
        startDate: DateTime(2026, 10, 19),
        endDate: DateTime(2026, 12, 31),
        doseNote: 'tok karnına',
      ),
    );
  });

  test('boş not null olarak yazılır, bitiş yoksa süresiz kalır', () async {
    viewModel.addTime(8, 0);

    await viewModel.save(doseNote: '   ');

    final schedule = repository.saved.single;
    expect(schedule.doseNote, isNull);
    expect(schedule.endDate, isNull);
  });

  test('tarihlerin saat bilgisi atılır', () {
    viewModel
      ..setStartDate(DateTime(2026, 11, 1, 15, 45))
      ..setEndDate(DateTime(2026, 11, 30, 23, 59));

    expect(viewModel.startDate, DateTime(2026, 11, 1));
    expect(viewModel.endDate, DateTime(2026, 11, 30));
  });

  test('kayıt hatası failed yapar, sonra yeniden denenebilir', () async {
    viewModel.addTime(8, 0);
    repository.saveFailure = Exception('yazılamadı');

    await viewModel.save();
    expect(viewModel.status, ScheduleSaveStatus.failed);
    expect(repository.saved, isEmpty);

    repository.saveFailure = null;
    await viewModel.save();

    expect(viewModel.status, ScheduleSaveStatus.saved);
    expect(repository.saved, hasLength(1));
  });

  test('kayıt sürerken gelen ikinci çağrı yok sayılır', () async {
    viewModel.addTime(8, 0);
    repository.saveGate = Completer<void>();

    final first = viewModel.save();
    expect(viewModel.status, ScheduleSaveStatus.saving);
    await viewModel.save();

    repository.saveGate!.complete();
    await first;

    expect(repository.saved, hasLength(1));
  });

  test('kayıttan sonra gelen çağrı yok sayılır', () async {
    viewModel.addTime(8, 0);

    await viewModel.save();
    await viewModel.save();

    expect(repository.saved, hasLength(1));
  });
}