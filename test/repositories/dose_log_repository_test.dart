// test/repositories/dose_log_repository_test.dart
//
// DoseLogRepository.idFor testleri: kimlik sabit ve doza özgüdür.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/repositories/dose_log_repository.dart';

void main() {
  test('aynı plan ve an her zaman aynı kimliği üretir', () {
    final at = DateTime(2026, 10, 18, 8);

    expect(
      DoseLogRepository.idFor('s1', at),
      DoseLogRepository.idFor('s1', DateTime(2026, 10, 18, 8)),
    );
  });

  test('farklı an ya da farklı plan farklı kimlik üretir', () {
    final at = DateTime(2026, 10, 18, 8);

    expect(
      DoseLogRepository.idFor('s1', at),
      isNot(DoseLogRepository.idFor('s1', DateTime(2026, 10, 18, 20))),
    );
    expect(
      DoseLogRepository.idFor('s1', at),
      isNot(DoseLogRepository.idFor('s2', at)),
    );
  });

  test('yerel ve UTC gösterimi aynı kimliği üretir', () {
    final local = DateTime(2026, 10, 18, 8);

    expect(
      DoseLogRepository.idFor('s1', local),
      DoseLogRepository.idFor('s1', local.toUtc()),
    );
  });
}