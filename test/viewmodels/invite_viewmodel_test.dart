// test/viewmodels/invite_viewmodel_test.dart
//
// InviteViewModel testleri: kod oluşturma, 24 saatlik süre, kod çakışmasında
// yeniden deneme, hata durumu ve dispose sonrası güvenlik.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/care_link_failure.dart';
import 'package:smartdose/models/caregiver_invite.dart';
import 'package:smartdose/viewmodels/invite_viewmodel.dart';

import '../helpers/fake_repositories.dart';

void main() {
  final now = DateTime(2026, 12, 2, 10);

  late FakeCareLinkRepository repository;
  late InviteViewModel viewModel;

  InviteViewModel build({Random? random}) => InviteViewModel(
        repository: repository,
        patientUid: 'patient-1',
        patientName: 'Ayşe',
        now: () => now,
        random: random ?? Random(1),
      );

  setUp(() {
    repository = FakeCareLinkRepository();
    viewModel = build();
  });

  tearDown(() {
    viewModel.dispose();
    repository.dispose();
  });

  test('başlangıçta boştadır', () {
    expect(viewModel.status, InviteStatus.idle);
    expect(viewModel.invite, isNull);
  });

  test('create 24 saat geçerli bir davet kaydeder', () async {
    await viewModel.create();

    final invite = viewModel.invite!;
    expect(viewModel.status, InviteStatus.ready);
    expect(invite.code, hasLength(6));
    expect(invite.patientUid, 'patient-1');
    expect(invite.patientName, 'Ayşe');
    expect(invite.createdAt, now);
    expect(invite.expiresAt, now.add(const Duration(hours: 24)));
    expect(repository.createdInvites.single, invite);
  });

  test('kod çakışırsa yeni kodla tekrar dener', () async {
    // Aynı tohumla üretilecek ilk kodu önceden "kullanılmış" yap.
    final firstCode = build(random: Random(7));
    await firstCode.create();
    final takenCode = firstCode.invite!.code;
    firstCode.dispose();
    repository.createdInvites.clear();

    final retrying = build(random: Random(7));
    await retrying.create();

    expect(retrying.status, InviteStatus.ready);
    expect(retrying.invite!.code, isNot(takenCode));
    expect(repository.invites.keys, contains(takenCode));
    retrying.dispose();
  });

  test('yazma hatasında durum failed olur, tekrar denenebilir', () async {
    repository.createFailure =
        const CareLinkFailure(CareLinkFailureCode.network);

    await viewModel.create();
    expect(viewModel.status, InviteStatus.failed);
    expect(viewModel.invite, isNull);

    repository.createFailure = null;
    await viewModel.create();
    expect(viewModel.status, InviteStatus.ready);
    expect(viewModel.invite, isA<CaregiverInvite>());
  });

  test('dispose sonrası create bir şey yapmaz', () async {
    final other = build();
    other.dispose();

    await other.create();

    expect(repository.createdInvites, isEmpty);
  });
}
