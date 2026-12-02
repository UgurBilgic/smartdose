// test/views/care/invite_caregiver_screen_test.dart
//
// InviteCaregiverScreen widget testleri: kodun ve geçerlilik süresinin
// gösterilmesi, yeni kod, hata ve tekrar dene.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/errors/care_link_failure.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/views/care/invite_caregiver_screen.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakeCareLinkRepository repository;

  setUp(() => repository = FakeCareLinkRepository());
  tearDown(() => repository.dispose());

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InviteCaregiverScreen(
          repository: repository,
          patientUid: 'patient-1',
          patientName: 'Ayşe',
          now: () => DateTime(2026, 12, 2, 10),
          random: Random(3),
        ),
      ),
    );
    // Kod oluşturma bir sonraki karede tamamlanır (sonsuz animasyon
    // nedeniyle pumpAndSettle kullanılmaz).
    await tester.pump();
    await tester.pump();
  }

  testWidgets('davet kodu ve geçerlilik süresi gösterilir, yeni kod üretilir',
      (tester) async {
    await pumpScreen(tester);

    final code = repository.createdInvites.single.code;
    expect(find.text('Bakıcı davet et'), findsOneWidget);
    expect(find.text(code), findsOneWidget);
    expect(find.textContaining('tarihine kadar geçerli.'), findsOneWidget);

    await tester.tap(find.text('Yeni kod oluştur'));
    await tester.pump();
    await tester.pump();

    expect(repository.createdInvites, hasLength(2));
    expect(find.text(repository.createdInvites.last.code), findsOneWidget);
  });

  testWidgets('hata mesajı gösterilir, tekrar dene kodu oluşturur',
      (tester) async {
    repository.createFailure =
        const CareLinkFailure(CareLinkFailureCode.network);
    await pumpScreen(tester);

    expect(
      find.text(
        'Davet kodu oluşturulamadı. İnternetini kontrol edip tekrar dene.',
      ),
      findsOneWidget,
    );

    repository.createFailure = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    await tester.pump();

    expect(repository.createdInvites, hasLength(1));
    expect(find.text(repository.createdInvites.single.code), findsOneWidget);
  });
}
