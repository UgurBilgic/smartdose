// test/views/auth/widgets/auth_form_layout_test.dart
//
// AuthFormLayout için widget testleri: içeriğin gösterilmesi, hata kutusunun
// yalnızca hata varken çizilmesi ve küçük ekranda taşma olmaması.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/views/auth/widgets/auth_form_layout.dart';

/// İskeleti uygulamanın açık temasıyla bir MaterialApp'e sarar.
Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

void main() {
  testWidgets('başlık, açıklama, alanlar ve alt bağlantı gösterilir',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AuthFormLayout(
          title: 'Başlık',
          subtitle: 'Açıklama',
          footer: Text('Alt bağlantı'),
          children: [Text('Alan 1'), Text('Alan 2')],
        ),
      ),
    );

    expect(find.text('Başlık'), findsOneWidget);
    expect(find.text('Açıklama'), findsOneWidget);
    expect(find.text('Alan 1'), findsOneWidget);
    expect(find.text('Alan 2'), findsOneWidget);
    expect(find.text('Alt bağlantı'), findsOneWidget);
  });

  testWidgets('hata varsa metin ve ikonla gösterilir', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AuthFormLayout(
          title: 'Başlık',
          subtitle: 'Açıklama',
          errorMessage: 'Bir hata oluştu',
          children: [],
        ),
      ),
    );

    expect(find.text('Bir hata oluştu'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('hata yoksa hata kutusu çizilmez', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AuthFormLayout(
          title: 'Başlık',
          subtitle: 'Açıklama',
          children: [],
        ),
      ),
    );

    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  testWidgets('footer verilmezse hata vermeden çizilir', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AuthFormLayout(
          title: 'Başlık',
          subtitle: 'Açıklama',
          children: [Text('Alan')],
        ),
      ),
    );

    expect(find.text('Alan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('küçük ekranda içerik kaydırılır, taşma olmaz', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrap(
        AuthFormLayout(
          title: 'Başlık',
          subtitle: 'Açıklama',
          errorMessage: 'Bir hata oluştu',
          footer: const Text('Alt bağlantı'),
          children: List.generate(
            10,
            (index) => SizedBox(height: 80, child: Text('Alan $index')),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}