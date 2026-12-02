// test/views/care/caregiver_home_screen_test.dart
//
// CaregiverHomeScreen widget testleri: boş durum, hasta listesi ve hasta
// ekranının açılması, davet koduyla hasta ekleme (başarı ve hata), çıkış.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/care_link.dart';
import 'package:smartdose/models/caregiver_invite.dart';
import 'package:smartdose/models/medication.dart';
import 'package:smartdose/repositories/medication_repository.dart';
import 'package:smartdose/views/care/caregiver_home_screen.dart';
import 'package:smartdose/views/care/caregiver_patient_screen.dart';

import '../../helpers/fake_repositories.dart';

/// Hep boş liste yayan sahte ilaç repository'si.
class _EmptyMedicationRepository implements MedicationRepository {
  @override
  String newId(String uid) => 'med-1';

  @override
  Stream<List<Medication>> watchAll(String uid) =>
      Stream<List<Medication>>.value(const []);

  @override
  Future<void> save(String uid, Medication medication) async {}

  @override
  Future<void> delete(String uid, String medicationId) async {}
}

void main() {
  final now = DateTime(2026, 12, 2, 10);

  late FakeCareLinkRepository repository;
  late int signOutCount;

  setUp(() {
    repository = FakeCareLinkRepository();
    signOutCount = 0;
  });
  tearDown(() => repository.dispose());

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CaregiverHomeScreen(
          careLinkRepository: repository,
          medicationRepository: _EmptyMedicationRepository(),
          scheduleRepository: FakeScheduleRepository(),
          doseLogRepository: FakeDoseLogRepository(),
          caregiverUid: 'caregiver-1',
          onSignOut: () => signOutCount++,
          now: () => now,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('bağlı hasta yoksa boş durum görünür, çıkış çalışır',
      (tester) async {
    await pumpScreen(tester);

    expect(find.text('Hastalarım'), findsOneWidget);
    expect(find.text('Henüz bağlı hastan yok.'), findsOneWidget);

    await tester.tap(find.byTooltip('Çıkış yap'));
    expect(signOutCount, 1);
  });

  testWidgets('hasta listelenir, dokununca hastanın ekranı açılır',
      (tester) async {
    repository.links = [
      CareLink(
        id: 'patient-1_caregiver-1',
        patientUid: 'patient-1',
        caregiverUid: 'caregiver-1',
        patientName: 'Ayşe',
        inviteCode: '123456',
        createdAt: DateTime(2026, 12, 1),
      ),
    ];
    await pumpScreen(tester);

    expect(find.text('Ayşe'), findsOneWidget);

    await tester.tap(find.text('Ayşe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CaregiverPatientScreen), findsOneWidget);
    // Bugün sekmesinin başlığı hasta adıdır; altta iki sekmeli gezinme var.
    expect(find.text('Ayşe'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(2));
  });

  testWidgets('geçerli davet koduyla hasta eklenir', (tester) async {
    repository.invites['123456'] = CaregiverInvite(
      code: '123456',
      patientUid: 'patient-1',
      patientName: 'Ayşe',
      createdAt: DateTime(2026, 12, 2, 9),
      expiresAt: DateTime(2026, 12, 3, 9),
    );
    await pumpScreen(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Bağlan'));
    await tester.pumpAndSettle();

    expect(repository.savedLinks.single.patientUid, 'patient-1');
    expect(find.text('Ayşe eklendi.'), findsOneWidget);
  });

  testWidgets('bulunamayan kod hata mesajı gösterir', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '999999');
    await tester.tap(find.text('Bağlan'));
    await tester.pumpAndSettle();

    expect(repository.savedLinks, isEmpty);
    expect(find.text('Bu kodla bir davet bulunamadı.'), findsOneWidget);
  });
}
