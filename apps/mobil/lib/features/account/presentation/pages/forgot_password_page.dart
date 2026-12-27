import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/account_session.dart';
import '../widgets/account_form.dart';
import '../widgets/code_field.dart';

/// Önce e-posta istenir, sonra gelen kodla yeni şifre belirlenir.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _isCodeSent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _requestCode() =>
      context.read<AccountSession>().forgotPassword(_email.text.trim());

  Future<void> _sendCode() async {
    await _requestCode();
    if (mounted) setState(() => _isCodeSent = true);
  }

  Future<void> _reset() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await context.read<AccountSession>().resetPassword(
          email: _email.text.trim(),
          code: _code.text,
          newPassword: _password.text,
        );
    messenger.showSnackBar(
      const SnackBar(content: Text('Şifreniz yenilendi ve giriş yapıldı.')),
    );
    if (mounted) context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ModulePage(
      title: 'Şifremi Unuttum',
      fallbackRoute: AppRoutes.login,
      children: _isCodeSent
          ? [
              AccountForm(
                key: const ValueKey<String>('reset'),
                submitLabel: 'Şifremi Yenile',
                onSubmit: _reset,
                fields: [
                  CodeField(
                    controller: _code,
                    email: _email.text.trim(),
                    onResend: _requestCode,
                  ),
                  PasswordField(
                    key: const ValueKey<String>('account-new-password'),
                    controller: _password,
                    label: 'Yeni şifre',
                    helperText: AccountValidators.passwordHint,
                    autofillHint: AutofillHints.newPassword,
                    validator: AccountValidators.newPassword,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Kod yalnızca bu adresle kayıtlı bir hesap varsa gönderilir.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
              TextButton(
                onPressed: () => setState(() => _isCodeSent = false),
                child: const Text('E-postayı düzelt'),
              ),
            ]
          : [
              Text(
                'Hesabınızın e-postasını yazın, şifrenizi yenilemeniz için '
                'kod gönderelim.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              AccountForm(
                key: const ValueKey<String>('request'),
                submitLabel: 'Kod Gönder',
                onSubmit: _sendCode,
                fields: [EmailField(controller: _email)],
              ),
            ],
    );
  }
}
