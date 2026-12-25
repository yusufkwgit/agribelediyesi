import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import 'auth_session.dart';
import 'password_field.dart';

/// Kullanıcının kendi şifresini değiştirmesi. [isRequired] geçici şifreyle
/// girildiğinde verilir; sayfa o zaman tek başına gösterilir.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, this.isRequired = false});

  final bool isRequired;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _repeat = TextEditingController();
  bool _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isBusy || !_form.currentState!.validate()) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await context
          .read<AuthSession>()
          .changePassword(_current.text, _new.text);
      TextInput.finishAutofillContext();
      messenger.showSnackBar(
        const SnackBar(content: Text('Şifreniz değiştirildi.')),
      );
      // Zorunluysa oturum güncellenince panel kendiliğinden açılır.
      if (mounted && !widget.isRequired) Navigator.pop(context);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _error = error.message;
        });
      }
    }
  }

  static String? _required(String? value) =>
      (value ?? '').isEmpty ? 'Bu alan zorunludur.' : null;

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Şifre değiştir',
      canChangePassword: false,
      body: Form(
        key: _form,
        child: AutofillGroup(
          child: PanelList(
            maxWidth: 480,
            children: [
              Text(
                widget.isRequired
                    ? 'Geçici şifreyle giriş yaptınız. Devam etmek için '
                        'kendi şifrenizi belirleyin.'
                    : 'Şifreniz değişince diğer cihazlardaki oturumlarınız '
                        'kapanır.',
              ),
              const SizedBox(height: AppSpacing.lg),
              PasswordField(
                controller: _current,
                label: widget.isRequired ? 'Geçici şifre' : 'Mevcut şifre',
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                controller: _new,
                label: 'Yeni şifre',
                helperText: 'En az 10 karakter; büyük harf, küçük harf, '
                    'rakam ve özel karakter içermeli.',
                autofillHint: AutofillHints.newPassword,
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                controller: _repeat,
                label: 'Yeni şifre (tekrar)',
                autofillHint: AutofillHints.newPassword,
                onSubmitted: _submit,
                validator: (value) =>
                    value == _new.text ? null : 'Şifreler aynı değil.',
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_error!, style: TextStyle(color: context.palette.error)),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _isBusy ? null : _submit,
                child: Text(_isBusy ? 'Kaydediliyor…' : 'Şifreyi değiştir'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
