// test/views/common/widgets/dose_status_chip_test.dart
//
// DoseStatusChip için widget testleri: her durumun doğru metin ve ikonla
// gösterildiği ve renklerin temadan geldiği doğrulanır.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/core/theme/status_colors.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/models/enums/dose_status.dart';
import 'package:smartdose/views/common/widgets/dose_status_chip.dart';
import 'package:smartdose/views/common/widgets/status_chip.dart';

/// Etiketi Türkçe yerelleştirme ve verilen temayla bir MaterialApp'e sarar.
Widget _wrap(Widget child, {required ThemeData theme}) {
  return MaterialApp(
    theme: theme,
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  // Her durum için beklenen metin ve ikon.
  final cases = <(String, DoseStatusChip, String, IconData)>[
    ('taken', const DoseStatusChip(DoseStatus.taken), 'Alındı',
        Icons.check_circle),
    ('skipped', const DoseStatusChip(DoseStatus.skipped), 'Atlandı',
        Icons.skip_next),
    ('missed', const DoseStatusChip(DoseStatus.missed), 'Kaçırıldı',
        Icons.cancel),
    ('pending', const DoseStatusChip.pending(), 'Bekliyor', Icons.schedule),
  ];

  for (final (name, chip, label, icon) in cases) {
    testWidgets('$name durumu doğru metin ve ikonla gösterilir',
        (tester) async {
      await tester.pumpWidget(_wrap(chip, theme: AppTheme.light));

      expect(find.text(label), findsOneWidget);
      expect(find.byIcon(icon), findsOneWidget);
    });
  }

  testWidgets('renkler koyu temada StatusColors.dark değerlerinden gelir',
      (tester) async {
    await tester.pumpWidget(
      _wrap(const DoseStatusChip(DoseStatus.taken), theme: AppTheme.dark),
    );

    // StatusChip'in zemin rengi, BoxDecoration içinde tutulur.
    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(StatusChip),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration as BoxDecoration;

    expect(decoration.color, StatusColors.dark.taken.background);
  });
}