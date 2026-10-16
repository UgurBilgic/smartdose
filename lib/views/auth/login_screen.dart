// lib/views/auth/login_screen.dart
//
// Giriş ekranı.
//
// E-posta ve şifre alanlarını gösterir, formu doğrular ve AuthViewModel.signIn
// ile oturum açmayı dener. Başarılı girişte bu ekran bir yere yönlendirmez:
// AuthGate, AuthViewModel.status değişince kök ekranı kendisi seçer.
//
// Kayıt ekranına geçiş de bu ekranın işi değildir; [onGoToRegister] geri
// çağrısıyla AuthGate'e bildirilir (Navigator.push kullanılmaz).
//
// Sunucudan dönen hata AuthFormLayout'taki hata kutusunda gösterilir. Form
// alanı hataları ise Validators ve .arb metinleriyle üretilir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/localized_messages.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/password_field.dart';

/// E-posta ve şifreyle giriş yapılan ekran.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onGoToRegister});

  /// "Kayıt ol" bağlantısına dokunulduğunda çağrılır.
  final VoidCallback onGoToRegister;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  /// Formu doğrular, geçerliyse giriş dener. Sonuç ViewModel durumuna yansır.
  /// E-postayı ViewModel kırpar; şifre olduğu gibi gönderilir.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthViewModel>().signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  /// Kayıt ekranına geçmeden önce eski giriş hatasını temizler.
  void _goToRegister() {
    context.read<AuthViewModel>().clearFailure();
    widget.onGoToRegister();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<AuthViewModel>();
    final failure = viewModel.failure;
    final isBusy = viewModel.isBusy;

    return Scaffold(
      body: AuthFormLayout(
        title: l10n.loginTitle,
        subtitle: l10n.loginSubtitle,
        errorMessage:
            failure == null ? null : l10n.messageForAuthFailure(failure),
        footer: TextButton(
          onPressed: isBusy ? null : _goToRegister,
          child: Text(l10n.goToRegister),
        ),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  onFieldSubmitted: (_) => _passwordFocusNode.requestFocus(),
                  decoration: InputDecoration(labelText: l10n.emailLabel),
                  validator: (value) {
                    final error = Validators.email(value);
                    return error == null
                        ? null
                        : l10n.messageForValidation(error);
                  },
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _passwordController,
                  focusNode: _passwordFocusNode,
                  label: l10n.passwordLabel,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!isBusy) _submit();
                  },
                  // Giriş ekranı şifre politikasını dayatmaz; yalnızca boş
                  // olmamasını ister. Yanlış şifreyi sunucu reddeder.
                  validator: (value) => (value == null || value.isEmpty)
                      ? l10n.messageForValidation(ValidationError.required)
                      : null,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: isBusy ? null : _submit,
                  child: isBusy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: l10n.loading,
                          ),
                        )
                      : Text(l10n.loginTitle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}