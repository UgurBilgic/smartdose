// test/viewmodels/medication_list_viewmodel_test.dart
//
// MedicationListViewModel testleri: yükleme, liste güncellemesi, akış hatası,
// yeniden deneme, silme (planlarla birlikte) ve silme hatası, dispose.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/viewmodels/medication_list_viewmodel.dart';

import '../helpers/fake_repositories.dart';

/// Elle yazılmış sahte ilaç repository'si. Her watchAll çağrısı yeni bir
/// akış açar; testler akışa [controllers] üzerinden veri verir.
class _FakeMedicationRepository implements MedicationRepository {
  final List<StreamController<List<Medication>>> controllers = [];

  /// Silinen ilaç kimlikleri.
  final List<String> deleted = [];

  /// Doluysa delete bu hatayı fırlatır.
  Exception? deleteFailure;

  /// Son açılan akış.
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

Medication _medication(String id, String name) => Medication(
      id: id,
      name: name,
      expiryDate: DateTime(2027, 3, 31),
      addedVia: MedicationSource.manual,
      createdAt: DateTime(2026, 10, 18, 9),
    );

void main() {
  late _FakeMedicationRepository repository;
  late FakeScheduleRepository schedules;
  late MedicationListViewModel viewModel;
  late int notifications;

  setUp(() {
    repository = _FakeMedicationRepository();
    schedules = FakeScheduleRepository();
    viewModel = MedicationListViewModel(
      repository: repository,
      scheduleRepository: schedules,
      uid: 'uid-1',
    );
    notifications = 0;
    viewModel.addListener(() => notifications++);
  });

  tearDown(() {
    viewModel.dispose();
    repository.dispose();
  });

  test('başlangıçta yükleniyor ve liste boş', () {
    expect(viewModel.status, MedicationListStatus.loading);
    expect(viewModel.medications, isEmpty);
  });

  test('ilk veri gelince ready olur ve liste dolar', () async {
    repository.current.add([_medication('a', 'Parol')]);
    await pumpEventQueue();

    expect(viewModel.status, MedicationListStatus.ready);
    expect(viewModel.medications.map((m) => m.name), ['Parol']);
  });

  test('boş liste de ready sayılır', () async {
    repository.current.add(const []);
    await pumpEventQueue();

    expect(viewModel.status, MedicationListStatus.ready);
    expect(viewModel.medications, isEmpty);
  });

  test('akıştan yeni liste gelince güncellenir', () async {
    repository.current.add([_medication('a', 'Parol')]);
    await pumpEventQueue();
    repository.current.add([
      _medication('a', 'Parol'),
      _medication('b', 'Aspirin'),
    ]);
    await pumpEventQueue();

    expect(viewModel.medications.map((m) => m.name), ['Parol', 'Aspirin']);
    expect(notifications, 2);
  });

  test('akış hatası error yapar ve listeyi boşaltır', () async {
    repository.current.add([_medication('a', 'Parol')]);
    await pumpEventQueue();
    repository.current.addError(Exception('okunamadı'));
    await pumpEventQueue();

    expect(viewModel.status, MedicationListStatus.error);
    expect(viewModel.medications, isEmpty);
  });

  test('retry hemen loading yapar ve yeni akışı dinler', () async {
    repository.current.addError(Exception('okunamadı'));
    await pumpEventQueue();

    viewModel.retry();

    expect(viewModel.status, MedicationListStatus.loading);
    expect(repository.controllers, hasLength(2));

    repository.current.add([_medication('a', 'Parol')]);
    await pumpEventQueue();

    expect(viewModel.status, MedicationListStatus.ready);
    expect(viewModel.medications.map((m) => m.name), ['Parol']);
  });

  test('retry sonrası eski akıştan gelen veri yok sayılır', () async {
    repository.current.addError(Exception('okunamadı'));
    await pumpEventQueue();

    viewModel.retry();
    repository.controllers.first.add([_medication('x', 'Eski')]);
    await pumpEventQueue();

    expect(viewModel.status, MedicationListStatus.loading);
    expect(viewModel.medications, isEmpty);
  });

  test('delete ilacı ve ilaca bağlı planları siler', () async {
    await viewModel.delete('a');

    expect(repository.deleted, ['a']);
    expect(schedules.deletedForMedication, ['a']);
    expect(viewModel.deleteFailed, isFalse);
  });

  test('silme hatası deleteFailed yapar, clearDeleteFailure temizler',
      () async {
    repository.deleteFailure = Exception('silinemedi');

    await viewModel.delete('a');
    expect(viewModel.deleteFailed, isTrue);
    // İlaç silinemediyse planlara dokunulmaz.
    expect(schedules.deletedForMedication, isEmpty);

    viewModel.clearDeleteFailure();
    expect(viewModel.deleteFailed, isFalse);
  });

  test('plan silme hatası ilaç silmeyi başarısız saymaz', () async {
    schedules.deleteForMedicationFailure = Exception('planlar silinemedi');

    await viewModel.delete('a');

    expect(repository.deleted, ['a']);
    expect(viewModel.deleteFailed, isFalse);
  });

  test('etkileşen ilaçlar için uyarı hesaplanır', () async {
    repository.current.add([
      _medication('a', 'Aspirin'),
      _medication('b', 'Varfarin'),
      _medication('c', 'Parol'),
    ]);
    await pumpEventQueue();

    // Varfarin hem aspirinle (ciddi) hem parasetamolle (orta) etkileşir.
    final warnings = viewModel.interactionWarnings;
    expect(warnings, hasLength(2));
    expect(warnings.first.first.name, 'Aspirin');
    expect(warnings.first.second.name, 'Varfarin');
    expect(warnings.last.second.name, 'Parol');
  });

  test('akış hatasında etkileşim uyarıları temizlenir', () async {
    repository.current.add([
      _medication('a', 'Aspirin'),
      _medication('b', 'Varfarin'),
    ]);
    await pumpEventQueue();
    expect(viewModel.interactionWarnings, isNotEmpty);

    repository.current.addError(Exception('okunamadı'));
    await pumpEventQueue();

    expect(viewModel.interactionWarnings, isEmpty);
  });

  test('dispose akış dinlemesini bırakır', () async {
    // setUp'taki ViewModel tearDown'da dispose edilir; burada ayrı bir tane
    // kurulur ki aynı nesne iki kez dispose edilmesin.
    final other = MedicationListViewModel(
      repository: repository,
      scheduleRepository: schedules,
      uid: 'uid-1',
    );
    expect(repository.current.hasListener, isTrue);

    other.dispose();
    await pumpEventQueue();

    expect(repository.current.hasListener, isFalse);
  });
}