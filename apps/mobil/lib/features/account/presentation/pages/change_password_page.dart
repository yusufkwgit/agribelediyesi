import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/account_session.dart';
import '../widgets/account_form.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await context
        .read<AccountSession>()
        .changePassword(_current.text, _next.text);
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Şifreniz değişti. Diğer cihazlardaki oturumlar kapatıldı.',
        ),
      ),
    );
    if (mounted) context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Şifre Değiştir',
      fallbackRoute: AppRoutes.profile,
      children: [
        AccountForm(
          submitLabel: 'Şifreyi Değiştir',
          onSubmit: _submit,
          fields: [
            PasswordField(
              key: const ValueKey<String>('account-password'),
              controller: _current,
              label: 'Mevcut şifre',
              validator: AccountValidators.currentPassword,
            ),
            PasswordField(
              key: const ValueKey<String>('account-new-password'),
              controller: _next,
              label: 'Yeni şifre',
              helperText: AccountValidators.passwordHint,
              autofillHint: AutofillHints.newPassword,
              validator: AccountValidators.newPassword,
            ),
          ],
        ),
      ],
    );
  }
}
