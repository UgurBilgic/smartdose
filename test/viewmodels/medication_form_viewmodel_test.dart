// test/viewmodels/medication_form_viewmodel_test.dart
//
// MedicationFormViewModel testleri: karekodlu ve elle kayıt, boş etken madde,
// durum geçişleri, hata ve yeniden deneme, tekrarlı çağrıların yok sayılması.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/utils/gs1_parser.dart';
import 'package:smartdose/models/drug_info.dart';
import 'package:smartdose/models/enums/medication_source.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/repositories/drug_catalog_repository.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/viewmodels/medication_form_viewmodel.dart';

import '../helpers/fake_repositories.dart';

/// Elle yazılmış sahte ilaç repository'si.
class _FakeMedicationRepository implements MedicationRepository {
  /// Kaydedilen ilaçlar (kullanıcı kimliğiyle birlikte).
  final List<({String uid, Medication medication})> saved = [];

  /// Doluysa save bu hatayı fırlatır.
  Exception? saveFailure;

  /// Doluysa save, ilacı kaydettikten sonra bu completer tamamlanana kadar bekler.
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
    saved.add((uid: uid, medication: medication));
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

  setUp(() => repository = _FakeMedicationRepository());

  MedicationFormViewModel createViewModel({
    Gs1Data? scan,
    DrugCatalogRepository? catalog,
  }) {
    final viewModel = MedicationFormViewModel(
      repository: repository,
      uid: 'uid-1',
      scanData: scan,
      catalog: catalog,
      now: () => now,
    );
    addTearDown(viewModel.dispose);
    return viewModel;
  }

  test('karekodlu kayıt: bilgiler karekoddan, ad ve tarih formdan gelir',
      () async {
    final viewModel = createViewModel(scan: scanData);

    await viewModel.save(
      name: '  Parol ',
      activeIngredient: ' Parasetamol ',
      expiryDate: DateTime(2027, 3, 31, 15, 30),
    );

    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.uid, 'uid-1');
    expect(
      repository.saved.single.medication,
      Medication(
        id: 'med-1',
        gtin: gtin,
        name: 'Parol',
        activeIngredient: 'Parasetamol',
        serialNumber: 'SN001',
        batchNumber: 'AB123',
        expiryDate: DateTime(2027, 3, 31),
        addedVia: MedicationSource.scan,
        createdAt: now,
      ),
    );
  });

  test('elle kayıt: karekod alanları boş, addedVia manual', () async {
    final viewModel = createViewModel();

    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));

    final medication = repository.saved.single.medication;
    expect(viewModel.isScanned, isFalse);
    expect(medication.gtin, isNull);
    expect(medication.serialNumber, isNull);
    expect(medication.batchNumber, isNull);
    expect(medication.addedVia, MedicationSource.manual);
  });

  test('boş ya da boşluktan oluşan etken madde null olur', () async {
    final viewModel = createViewModel();

    await viewModel.save(
      name: 'Aspirin',
      activeIngredient: '   ',
      expiryDate: DateTime(2028, 1, 15),
    );

    expect(repository.saved.single.medication.activeIngredient, isNull);
  });

  test('başarılı kayıt idle -> saved durumunu verir', () async {
    final viewModel = createViewModel();
    expect(viewModel.status, MedicationSaveStatus.idle);

    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));

    expect(viewModel.status, MedicationSaveStatus.saved);
  });

  test('hata failed yapar, sonra yeniden denenebilir', () async {
    final viewModel = createViewModel();
    repository.saveFailure = Exception('yazılamadı');

    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));
    expect(viewModel.status, MedicationSaveStatus.failed);
    expect(repository.saved, isEmpty);

    repository.saveFailure = null;
    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));

    expect(viewModel.status, MedicationSaveStatus.saved);
    expect(repository.saved, hasLength(1));
  });

  test('kayıt sürerken gelen ikinci çağrı yok sayılır', () async {
    final viewModel = createViewModel();
    repository.saveGate = Completer<void>();

    final first =
        viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));
    expect(viewModel.status, MedicationSaveStatus.saving);
    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));

    repository.saveGate!.complete();
    await first;

    expect(repository.saved, hasLength(1));
  });

  test('kayıttan sonra gelen çağrı yok sayılır', () async {
    final viewModel = createViewModel();

    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));
    await viewModel.save(name: 'Aspirin', expiryDate: DateTime(2028, 1, 15));

    expect(repository.saved, hasLength(1));
  });

  test('katalogda bulunan ilaç bilgisi catalogInfo\'ya yazılır', () async {
    final catalog = FakeDrugCatalogRepository()
      ..items[gtin] = const DrugInfo(name: 'PAROL', activeIngredient: 'PARASETAMOL');
    final viewModel = createViewModel(scan: scanData, catalog: catalog);

    await viewModel.lookUpScannedDrug();

    expect(viewModel.catalogChecked, isTrue);
    expect(viewModel.catalogInfo,
        const DrugInfo(name: 'PAROL', activeIngredient: 'PARASETAMOL'));
  });

  test('karekod ya da katalog yoksa arama yapılmaz', () async {
    final manual = createViewModel(catalog: FakeDrugCatalogRepository());
    final noCatalog = createViewModel(scan: scanData);

    await manual.lookUpScannedDrug();
    await noCatalog.lookUpScannedDrug();

    expect(manual.catalogChecked, isFalse);
    expect(noCatalog.catalogChecked, isFalse);
  });

  test('arama hatası bulunamadı sayılır', () async {
    final catalog = FakeDrugCatalogRepository()..failure = Exception('okunamadı');
    final viewModel = createViewModel(scan: scanData, catalog: catalog);

    await viewModel.lookUpScannedDrug();

    expect(viewModel.catalogChecked, isTrue);
    expect(viewModel.catalogInfo, isNull);
  });
}
