// lib/views/auth/register_screen.dart
//
// Kayıt ekranı.
//
// Ad soyad, e-posta, şifre ve şifre tekrarı alanlarını gösterir, formu
// doğrular ve AuthViewModel.signUp ile hesap açmayı dener. Başarılı kayıtta
// bu ekran bir yere yönlendirmez: AuthGate, AuthViewModel.status değişince
// (needsRole) kök ekranı kendisi seçer.
//
// Giriş ekranına geçiş [onGoToLogin] geri çağrısıyla AuthGate'e bildirilir
// (Navigator.push kullanılmaz). Sunucudan dönen hata AuthFormLayout'taki
// hata kutusunda, form alanı hataları ise alanların altında gösterilir.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/localized_messages.dart';
import 'widgets/auth_form_layout.dart';
import 'widgets/password_field.dart';

/// Yeni hesap oluşturulan ekran.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onGoToLogin});

  /// "Giriş yap" bağlantısına dokunulduğunda çağrılır.
  final VoidCallback onGoToLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmFocusNode = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  /// Formu doğrular, geçerliyse kayıt dener. Sonuç ViewModel durumuna yansır.
  /// Ad ve e-postayı ViewModel kırpar; şifre olduğu gibi gönderilir.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthViewModel>().signUp(
          displayName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  /// Giriş ekranına geçmeden önce eski kayıt hatasını temizler.
  void _goToLogin() {
    context.read<AuthViewModel>().clearFailure();
    widget.onGoToLogin();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<AuthViewModel>();
    final failure = viewModel.failure;
    final isBusy = viewModel.isBusy;

    return Scaffold(
      body: AuthFormLayout(
        title: l10n.registerTitle,
        subtitle: l10n.registerSubtitle,
        errorMessage:
            failure == null ? null : l10n.messageForAuthFailure(failure),
        footer: TextButton(
          onPressed: isBusy ? null : _goToLogin,
          child: Text(l10n.goToLogin),
        ),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  onFieldSubmitted: (_) => _emailFocusNode.requestFocus(),
                  decoration: InputDecoration(labelText: l10n.displayNameLabel),
                  validator: (value) {
                    final error = Validators.displayName(value);
                    return error == null
                        ? null
                        : l10n.messageForValidation(error);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  focusNode: _emailFocusNode,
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
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _confirmFocusNode.requestFocus(),
                  validator: (value) {
                    final error = Validators.password(value);
                    return error == null
                        ? null
                        : l10n.messageForValidation(error);
                  },
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _confirmController,
                  focusNode: _confirmFocusNode,
                  label: l10n.confirmPasswordLabel,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) {
                    if (!isBusy) _submit();
                  },
                  validator: (value) {
                    final error = Validators.confirmPassword(
                      value,
                      _passwordController.text,
                    );
                    return error == null
                        ? null
                        : l10n.messageForValidation(error);
                  },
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
                      : Text(l10n.registerButton),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}