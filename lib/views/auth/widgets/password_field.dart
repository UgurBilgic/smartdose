// -----------------------------------------------------------------------------
// password_field.dart
//
// Göster/gizle düğmesi olan şifre giriş alanı.
//
// Giriş ve kayıt formlarındaki şifre ile şifre tekrarı alanları bu widget'ı
// kullanır. Alan yalnızca görünüm ve görünürlük davranışından sorumludur:
//  - Doğrulama kuralları dışarıdan [validator] ile verilir (Validators ve
//    messageForValidation bağlantısını ekran kurar).
//  - Etiket dışarıdan verilir (şifre / şifre tekrarı için farklıdır).
//  - Düğmenin ipucu metni .arb dosyasından okunur, ekran okuyucu etiketi de
//    odur.
//
// Görünürlük durumu widget'ın yerel durumudur ve metin controller'da
// tutulduğu için göster/gizle sırasında yazılan şifre korunur.
// -----------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:smartdose/l10n/app_localizations.dart';

/// Şifre girişi için göster/gizle düğmeli metin alanı.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.password],
    this.focusNode,
    this.onFieldSubmitted,
  });

  /// Yazılan şifreyi tutan controller. Yaşam döngüsü çağıranındır.
  final TextEditingController controller;

  /// Alanın etiketi (ör. "Şifre" ya da "Şifre tekrarı").
  final String label;

  /// Form doğrulayıcısı. Hata varsa kullanıcıya gösterilecek metni döndürür.
  final String? Function(String?)? validator;

  /// Klavyedeki eylem düğmesi (ör. next, done).
  final TextInputAction? textInputAction;

  /// Parola yöneticileri için ipuçları. Kayıtta `newPassword` verilebilir.
  final Iterable<String>? autofillHints;

  /// Odak yönetimi gerekiyorsa dışarıdan verilen odak düğümü.
  final FocusNode? focusNode;

  /// Klavyeden gönderme eylemi yapıldığında çağrılır.
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  /// Şifre başlangıçta gizlidir.
  bool _obscured = true;

  void _toggleVisibility() {
    setState(() => _obscured = !_obscured);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: _obscured,
      // Şifre klavye sözlüğüne ya da öneri listesine taşınmasın.
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onFieldSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        // IconButton en az 48x48 dp dokunma alanı sağlar. Tooltip aynı
        // zamanda ekran okuyucu etiketidir.
        suffixIcon: IconButton(
          tooltip: _obscured ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: _toggleVisibility,
        ),
      ),
    );
  }
}