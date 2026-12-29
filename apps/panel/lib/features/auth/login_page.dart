import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/panel_theme.dart';
import '../../app/theme_mode_controller.dart';
import 'auth_session.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isBusy || !_form.currentState!.validate()) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await context
          .read<AuthSession>()
          .login(_email.text.trim(), _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(actions: const [
        ThemeModeButton(),
        SizedBox(width: AppSpacing.sm),
      ]),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                color: context.palette.background,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Form(
                    key: _form,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: PanelLogo(size: 120)),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Ağrı Belediyesi',
                            style: textTheme.headlineLarge
                                ?.copyWith(color: context.palette.brandText),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'Mobil Uygulama Yönetim Paneli',
                            style: textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          TextFormField(
                            controller: _email,
                            decoration:
                                const InputDecoration(labelText: 'E-posta'),
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            validator: (value) => (value ?? '').contains('@')
                                ? null
                                : 'Geçerli bir e-posta girin.',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PasswordField(
                            controller: _password,
                            label: 'Şifre',
                            onSubmitted: _submit,
                            validator: (value) => (value ?? '').isEmpty
                                ? 'Şifrenizi girin.'
                                : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              _error!,
                              style: textTheme.bodyMedium
                                  ?.copyWith(color: context.palette.error),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton(
                            onPressed: _isBusy ? null : _submit,
                            child: Text(
                              _isBusy ? 'Giriş yapılıyor…' : 'Giriş yap',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
