// test/helpers/fake_repositories.dart
//
// Birden çok testin paylaştığı, elle yazılmış sahte repository'ler. İkisi de
// boş veri yayar; yalnızca kabuk ve uygulama testlerinde Bugün ekranının
// yüklenebilmesi için gerekir.

import 'package:smartdose/models/dose_log.dart';
import 'package:smartdose/models/schedule.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';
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