import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../data/account_session.dart';
import 'account_form.dart';
import 'code_field.dart';

/// Kayıt ve girişte ortak ikinci adım: e-postayı kodla doğrulama.
class ConfirmEmailForm extends StatefulWidget {
  const ConfirmEmailForm({
    super.key,
    required this.email,
    required this.password,
    required this.onBack,
  });

  final String email;
  final String password;

  /// Önceki adıma dönüp bilgileri düzeltmek için.
  final VoidCallback onBack;

  @override
  State<ConfirmEmailForm> createState() => _ConfirmEmailFormState();
}

class _ConfirmEmailFormState extends State<ConfirmEmailForm> {
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await context.read<AccountSession>().confirmEmail(
          email: widget.email,
          code: _code.text,
          password: widget.password,
        );
    if (mounted) context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountForm(
          submitLabel: 'Doğrula',
          onSubmit: _submit,
          fields: [
            CodeField(
              controller: _code,
              email: widget.email,
              onResend: () =>
                  context.read<AccountSession>().resendCode(widget.email),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: widget.onBack,
          child: const Text('Bilgilerimi düzelt'),
        ),
      ],
    );
  }
}
