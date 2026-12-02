// test/helpers/fake_repositories.dart
//
// Birden çok testin paylaştığı, elle yazılmış sahte repository'ler. Plan ve
// doz kaydı fake'leri boş veri yayar (kabuk ve uygulama testlerinde Bugün
// ekranının yüklenebilmesi için). FakeCareLinkRepository davetleri ve
// bağlantıları bellekte tutar; hata alanlarıyla başarısızlık denenir.

import 'dart:async';

import 'package:smartdose/core/errors/care_link_failure.dart';
import 'package:smartdose/models/care_link.dart';
import 'package:smartdose/models/caregiver_invite.dart';
import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/drug_info.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/care_link_repository.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
import 'package:smartdose/repositories/drug_catalog_repository.dart';
import 'package:smartdose/repositories/schedule_repository.dart';

/// Hep boş liste yayan, kaydedilen planları tutan sahte plan repository'si.
class FakeScheduleRepository implements ScheduleRepository {
  /// Kaydedilen planlar.
  final List<Schedule> saved = [];

  /// deleteForMedication ile planları silinen ilaç kimlikleri.
  final List<String> deletedForMedication = [];

  /// Doluysa deleteForMedication bu hatayı fırlatır.
  Exception? deleteForMedicationFailure;

  @override
  String newId(String uid) => 's-${saved.length + 1}';

  @override
  Stream<List<Schedule>> watchAll(String uid) =>
      Stream<List<Schedule>>.value(const []);

  @override
  Future<void> save(String uid, Schedule schedule) async {
    saved.add(schedule);
  }

  @override
  Future<void> delete(String uid, String scheduleId) async {}

  @override
  Future<void> deleteForMedication(String uid, String medicationId) async {
    final failure = deleteForMedicationFailure;
    if (failure != null) throw failure;
    deletedForMedication.add(medicationId);
  }
}

/// Hep boş liste yayan sahte doz kaydı repository'si.
class FakeDoseLogRepository implements DoseLogRepository {
  @override
  Stream<List<DoseLog>> watchRange(String uid, DateTime from, DateTime to) =>
      Stream<List<DoseLog>>.value(const []);

  @override
  Future<void> save(String uid, DoseLog log) async {}
}

/// Davetleri ve bağlantıları bellekte tutan sahte repository.
///
/// watchForCaregiver dinlenmeye başlayınca o anki [links] listesini hemen
/// yayar; [emitLinks] ile yeni liste verilir, [emitError] ile akış hatası.
class FakeCareLinkRepository implements CareLinkRepository {
  /// Kayıtlı davetler (kod -> davet).
  final Map<String, CaregiverInvite> invites = {};

  /// Bakıcıya ait bağlantılar (akışın yaydığı liste).
  List<CareLink> links = [];

  /// createInvite ile başarıyla yazılan davetler.
  final List<CaregiverInvite> createdInvites = [];

  /// saveLink ile yazılan bağlantılar.
  final List<CareLink> savedLinks = [];

  /// Açılan izleme akışları.
  final List<StreamController<List<CareLink>>> controllers = [];

  /// Doluysa createInvite bu hatayı fırlatır.
  Object? createFailure;

  /// Doluysa getInvite bu hatayı fırlatır.
  Object? getFailure;

  /// Doluysa saveLink bu hatayı fırlatır.
  Object? saveFailure;

  @override
  Future<void> createInvite(CaregiverInvite invite) async {
    final failure = createFailure;
    if (failure != null) throw failure;
    if (invites.containsKey(invite.code)) {
      throw const CareLinkFailure(CareLinkFailureCode.codeTaken);
    }
    invites[invite.code] = invite;
    createdInvites.add(invite);
  }

  @override
  Future<CaregiverInvite?> getInvite(String code) async {
    final failure = getFailure;
    if (failure != null) throw failure;
    return invites[code];
  }

  @override
  Future<void> saveLink(CareLink link) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    savedLinks.add(link);
  }

  @override
  Stream<List<CareLink>> watchForCaregiver(String caregiverUid) {
    late final StreamController<List<CareLink>> controller;
    controller = StreamController<List<CareLink>>(
      onListen: () => controller.add(links),
    );
    controllers.add(controller);
    return controller.stream;
  }

  /// Listeyi değiştirip son akıştan yayar.
  void emitLinks(List<CareLink> value) {
    links = value;
    controllers.last.add(value);
  }

  /// Son akışa hata verir.
  void emitError() => controllers.last.addError(Exception('okunamadı'));

  /// Akışları kapatır (dinleyicisi olmayanlar için sonuç beklenmez).
  void dispose() {
    for (final controller in controllers) {
      unawaited(controller.close());
    }
  }
}

/// GTIN -> ilaç haritasından arayan sahte katalog.
class FakeDrugCatalogRepository implements DrugCatalogRepository {
  /// Kayıtlı ilaçlar (GTIN -> bilgi).
  final Map<String, DrugInfo> items = {};

  /// Doluysa findByGtin bu hatayı fırlatır.
  Object? failure;

  @override
  Future<DrugInfo?> findByGtin(String gtin) async {
    final error = failure;
    if (error != null) throw error;
    return items[gtin];
  }
}
