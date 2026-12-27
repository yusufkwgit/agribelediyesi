import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/account_session.dart';
import '../widgets/account_form.dart';
import '../widgets/confirm_email_form.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _needsConfirmation = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await context
          .read<AccountSession>()
          .login(_email.text.trim(), _password.text);
    } on ApiException catch (error) {
      if (error.statusCode != 403) rethrow;
      if (mounted) setState(() => _needsConfirmation = true);
      return;
    }
    if (mounted) context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: _needsConfirmation ? 'E-postanızı Doğrulayın' : 'Giriş Yap',
      fallbackRoute: AppRoutes.profile,
      children: _needsConfirmation
          ? [
              ConfirmEmailForm(
                email: _email.text.trim(),
                password: _password.text,
                onBack: () => setState(() => _needsConfirmation = false),
              ),
            ]
          : [
              AccountForm(
                submitLabel: 'Giriş Yap',
                onSubmit: _submit,
                fields: [
                  EmailField(controller: _email),
                  PasswordField(
                    key: const ValueKey<String>('account-password'),
                    controller: _password,
                    label: 'Şifre',
                    validator: AccountValidators.currentPassword,
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push(AppRoutes.forgotPassword),
                  child: const Text('Şifremi unuttum'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Google Cloud kaydı yapılınca etkinleştirilecek.
              OutlinedButton.icon(
                onPressed: null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.g_mobiledata),
                label: const Text('Google ile giriş yap (Yakında)'),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextButton(
                onPressed: () => context.pushReplacement(AppRoutes.register),
                child: const Text('Hesabınız yok mu? Kayıt olun'),
              ),
            ],
    );
  }
}
