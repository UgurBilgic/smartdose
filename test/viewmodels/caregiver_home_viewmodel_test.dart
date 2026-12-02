// test/viewmodels/caregiver_home_viewmodel_test.dart
//
// CaregiverHomeViewModel testleri: liste izleme, hata ve tekrar dene,
// davet koduyla bağlanma (başarı, biçim, bulunamadı, kendi daveti, süre
// dolumu, zaten bağlı, ağ ve bilinmeyen hata) ve dispose.

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/care_link_failure.dart';
import 'package:smartdose/models/care_link.dart';
import 'package:smartdose/models/caregiver_invite.dart';
import 'package:smartdose/viewmodels/caregiver_home_viewmodel.dart';

import '../helpers/fake_repositories.dart';

void main() {
  final now = DateTime(2026, 12, 2, 10);

  late FakeCareLinkRepository repository;
  late CaregiverHomeViewModel viewModel;

  CaregiverInvite invite({
    String code = '123456',
    String patientUid = 'patient-1',
    DateTime? expiresAt,
  }) =>
      CaregiverInvite(
        code: code,
        patientUid: patientUid,
        patientName: 'Ayşe',
        createdAt: DateTime(2026, 12, 2, 9),
        expiresAt: expiresAt ?? DateTime(2026, 12, 3, 9),
      );

  CareLink link(String patientUid, String name) => CareLink(
        id: '${patientUid}_caregiver-1',
        patientUid: patientUid,
        caregiverUid: 'caregiver-1',
        patientName: name,
        inviteCode: '111111',
        createdAt: DateTime(2026, 12, 1),
      );

  setUp(() {
    repository = FakeCareLinkRepository();
    viewModel = CaregiverHomeViewModel(
      repository: repository,
      caregiverUid: 'caregiver-1',
      now: () => now,
    );
  });

  tearDown(() {
    viewModel.dispose();
    repository.dispose();
  });

  test('ilk veri gelince ready olur', () async {
    await pumpEventQueue();

    expect(viewModel.status, CaregiverHomeStatus.ready);
    expect(viewModel.links, isEmpty);
  });

  test('akıştan gelen bağlantılar listelenir', () async {
    await pumpEventQueue();
    repository.emitLinks([link('p1', 'Ali'), link('p2', 'Ayşe')]);
    await pumpEventQueue();

    expect(viewModel.links.map((l) => l.patientName), ['Ali', 'Ayşe']);
  });

  test('akış hatası error yapar, retry yeniden dinler', () async {
    await pumpEventQueue();
    repository.emitError();
    await pumpEventQueue();
    expect(viewModel.status, CaregiverHomeStatus.error);

    viewModel.retry();
    expect(viewModel.status, CaregiverHomeStatus.loading);
    await pumpEventQueue();

    expect(repository.controllers, hasLength(2));
    expect(viewModel.status, CaregiverHomeStatus.ready);
  });

  test('geçerli kodla bağlantı kaydedilir ve hasta adı döner', () async {
    repository.invites['123456'] = invite();

    final name = await viewModel.link(' 123 456 ');

    expect(name, 'Ayşe');
    expect(viewModel.linkFailure, isNull);
    expect(viewModel.isLinking, isFalse);
    final saved = repository.savedLinks.single;
    expect(saved.id, 'patient-1_caregiver-1');
    expect(saved.patientUid, 'patient-1');
    expect(saved.caregiverUid, 'caregiver-1');
    expect(saved.patientName, 'Ayşe');
    expect(saved.inviteCode, '123456');
    expect(saved.createdAt, now);
  });

  test('biçimi hatalı kod repository\'ye gitmeden reddedilir', () async {
    repository.getFailure = StateError('çağrılmamalı');

    final name = await viewModel.link('12ab');

    expect(name, isNull);
    expect(viewModel.linkFailure, CareLinkFailureCode.invalidCode);
  });

  test('olmayan davet notFound verir', () async {
    final name = await viewModel.link('999999');

    expect(name, isNull);
    expect(viewModel.linkFailure, CareLinkFailureCode.notFound);
    expect(repository.savedLinks, isEmpty);
  });

  test('bakıcının kendi daveti notFound sayılır', () async {
    repository.invites['123456'] = invite(patientUid: 'caregiver-1');

    await viewModel.link('123456');

    expect(viewModel.linkFailure, CareLinkFailureCode.notFound);
    expect(repository.savedLinks, isEmpty);
  });

  test('süresi dolmuş davet expired verir', () async {
    repository.invites['123456'] = invite(expiresAt: now);

    await viewModel.link('123456');

    expect(viewModel.linkFailure, CareLinkFailureCode.expired);
    expect(repository.savedLinks, isEmpty);
  });

  test('zaten bağlı hasta yeniden yazılmaz, başarılı sayılır', () async {
    await pumpEventQueue();
    repository.emitLinks([link('patient-1', 'Ayşe')]);
    await pumpEventQueue();
    repository.invites['123456'] = invite();

    final name = await viewModel.link('123456');

    expect(name, 'Ayşe');
    expect(repository.savedLinks, isEmpty);
  });

  test('ağ hatası network, diğer hatalar unknown olur', () async {
    repository.getFailure =
        const CareLinkFailure(CareLinkFailureCode.network);
    await viewModel.link('123456');
    expect(viewModel.linkFailure, CareLinkFailureCode.network);

    repository.getFailure = null;
    repository.invites['123456'] = invite();
    repository.saveFailure = Exception('izin yok');
    await viewModel.link('123456');
    expect(viewModel.linkFailure, CareLinkFailureCode.unknown);

    viewModel.clearLinkFailure();
    expect(viewModel.linkFailure, isNull);
  });

  test('dispose akış dinlemesini bırakır', () async {
    // setUp'taki örnek tearDown'da dispose edilir; burada ayrı örnek kurulur.
    final other = CaregiverHomeViewModel(
      repository: repository,
      caregiverUid: 'caregiver-1',
    );
    await pumpEventQueue();
    expect(repository.controllers.last.hasListener, isTrue);

    other.dispose();
    await pumpEventQueue();

    expect(repository.controllers.last.hasListener, isFalse);
  });
}
