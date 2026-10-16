// -----------------------------------------------------------------------------
// password_field_test.dart
//
// PasswordField widget testleri: başlangıçta gizli olma, göster/gizle düğmesi,
// metnin korunması, doğrulayıcı bağlantısı, klavyeden gönderme ve dokunma
// alanı boyutu.
// -----------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartdose/l10n/app_localizations.dart';
import 'package:smartdose/core/theme/app_theme.dart';
import 'package:smartdose/views/auth/widgets/password_field.dart';

void main() {
  /// Alanı Türkçe yerelleştirme ve uygulama temasıyla sarıp ekrana basar.
  Future<void> pumpField(
    WidgetTester tester, {
    required TextEditingController controller,
    String? Function(String?)? validator,
    ValueChanged<String>? onFieldSubmitted,
    GlobalKey<FormState>? formKey,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Form(
            key: formKey,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: PasswordField(
                controller: controller,
                label: 'Şifre',
                validator: validator,
                onFieldSubmitted: onFieldSubmitted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Alandaki gerçek giriş bileşeninin gizleme durumunu okur.
  bool isObscured(WidgetTester tester) {
    return tester.widget<EditableText>(find.byType(EditableText)).obscureText;
  }

  testWidgets('şifre başlangıçta gizlidir ve etiket görünür', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpField(tester, controller: controller);

    expect(isObscured(tester), isTrue);
    expect(find.text('Şifre'), findsOneWidget);
    expect(find.byTooltip('Şifreyi göster'), findsOneWidget);
  });

  testWidgets('düğmeye dokununca şifre görünür olur ve ipucu değişir',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpField(tester, controller: controller);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();

    expect(isObscured(tester), isFalse);
    expect(find.byTooltip('Şifreyi gizle'), findsOneWidget);
    expect(find.byTooltip('Şifreyi göster'), findsNothing);
  });

  testWidgets('ikinci dokunuş şifreyi tekrar gizler', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpField(tester, controller: controller);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    await tester.tap(find.byTooltip('Şifreyi gizle'));
    await tester.pump();

    expect(isObscured(tester), isTrue);
    expect(find.byTooltip('Şifreyi göster'), findsOneWidget);
  });

  testWidgets('göster/gizle sırasında yazılan metin korunur', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpField(tester, controller: controller);
    await tester.enterText(find.byType(TextFormField), 'gizli123');
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();

    expect(controller.text, 'gizli123');
  });

  testWidgets('doğrulayıcının hata metni alanın altında gösterilir',
      (tester) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    addTearDown(controller.dispose);

    await pumpField(
      tester,
      controller: controller,
      formKey: formKey,
      validator: (value) =>
          (value == null || value.isEmpty) ? 'Bu alan boş bırakılamaz.' : null,
    );

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();

    expect(find.text('Bu alan boş bırakılamaz.'), findsOneWidget);
  });

  testWidgets('klavyeden gönderme eylemi onFieldSubmitted\'ı çağırır',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? submitted;

    await pumpField(
      tester,
      controller: controller,
      onFieldSubmitted: (value) => submitted = value,
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'gizli123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(submitted, 'gizli123');
  });

  testWidgets('göster/gizle düğmesinin dokunma alanı en az 48 dp\'dir',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpField(tester, controller: controller);

    final size = tester.getSize(find.byType(IconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}