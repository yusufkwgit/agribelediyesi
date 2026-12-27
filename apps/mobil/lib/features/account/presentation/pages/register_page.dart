import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/account_session.dart';
import '../widgets/account_form.dart';
import '../widgets/confirm_email_form.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _hasReadNotice = false;
  bool _isCodeSent = false;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await context.read<AccountSession>().register(
          fullName: _fullName.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
    if (mounted) setState(() => _isCodeSent = true);
  }

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: _isCodeSent ? 'E-postanızı Doğrulayın' : 'Kayıt Ol',
      fallbackRoute: AppRoutes.profile,
      children: _isCodeSent
          ? [
              ConfirmEmailForm(
                email: _email.text.trim(),
                password: _password.text,
                onBack: () => setState(() => _isCodeSent = false),
              ),
            ]
          : [
              AccountForm(
                submitLabel: 'Kayıt Ol',
                onSubmit: _submit,
                fields: [
                  TextFormField(
                    key: const ValueKey<String>('account-name'),
                    controller: _fullName,
                    decoration: const InputDecoration(
                      labelText: 'Ad soyad',
                      counterText: '',
                    ),
                    maxLength: 150,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    validator: AccountValidators.name,
                  ),
                  EmailField(controller: _email),
                  PasswordField(
                    key: const ValueKey<String>('account-password'),
                    controller: _password,
                    label: 'Şifre',
                    helperText: AccountValidators.passwordHint,
                    autofillHint: AutofillHints.newPassword,
                    validator: AccountValidators.newPassword,
                  ),
                  _PrivacyNoticeField(
                    initialValue: _hasReadNotice,
                    onChanged: (value) => _hasReadNotice = value,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => context.pushReplacement(AppRoutes.login),
                child: const Text('Hesabınız var mı? Giriş yapın'),
              ),
            ],
    );
  }
}

/// İşaretlenmeden kayıt gönderilemeyen aydınlatma metni kutusu.
class _PrivacyNoticeField extends StatelessWidget {
  const _PrivacyNoticeField({
    required this.initialValue,
    required this.onChanged,
  });

  final bool initialValue;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return FormField<bool>(
      initialValue: initialValue,
      validator: (value) =>
          value! ? null : 'Devam etmek için metni okuyup işaretleyin.',
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            value: field.value,
            onChanged: (value) {
              field.didChange(value);
              onChanged(value!);
            },
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'KVKK aydınlatma metnini okudum.',
              style: textTheme.bodyMedium,
            ),
          ),
          if (field.errorText case final String error)
            Text(
              error,
              style:
                  textTheme.bodySmall?.copyWith(color: context.palette.error),
            ),
          TextButton(
            onPressed: () => context.push(AppRoutes.privacyNotice),
            child: const Text('Metni oku'),
          ),
        ],
      ),
    );
  }
}
