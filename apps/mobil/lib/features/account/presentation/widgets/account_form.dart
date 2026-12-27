import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hesap ekranlarının ortak formu: alanlar, hata iletisi ve gönder düğmesi.
class AccountForm extends StatefulWidget {
  const AccountForm({
    super.key,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
  });

  final List<Widget> fields;
  final String submitLabel;

  /// Attığı [ApiException] iletisi formda gösterilir.
  final Future<void> Function() onSubmit;

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  bool _isBusy = false;
  String? _error;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_isBusy || !_form.currentState!.validate()) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final Widget field in widget.fields) ...[
              field,
              const SizedBox(height: AppSpacing.lg),
            ],
            if (_error case final String error) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.palette.error),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              onPressed: _isBusy ? null : _submit,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              child: Text(_isBusy ? 'Lütfen bekleyin...' : widget.submitLabel),
            ),
          ],
        ),
      ),
    );
  }
}

abstract final class AccountValidators {
  static const int minPasswordLength = 10;
  static const String passwordHint =
      'En az $minPasswordLength karakter; büyük harf, küçük harf, rakam ve '
      'özel karakter içermeli.';

  static String? email(String? value) =>
      RegExp(r'^\S+@\S+\.\S+$').hasMatch((value ?? '').trim())
          ? null
          : 'Geçerli bir e-posta girin.';

  static String? name(String? value) =>
      (value ?? '').trim().isEmpty ? 'Adınızı ve soyadınızı yazın.' : null;

  static String? currentPassword(String? value) =>
      (value ?? '').isEmpty ? 'Şifrenizi girin.' : null;

  /// Diğer kuralları sunucu denetler ve Türkçe açıklar.
  static String? newPassword(String? value) =>
      (value ?? '').length < minPasswordLength ? passwordHint : null;

  static String? code(String? value) =>
      (value ?? '').length == 6 ? null : '6 haneli kodu girin.';
}

class EmailField extends StatelessWidget {
  const EmailField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const ValueKey<String>('account-email'),
      controller: controller,
      decoration: const InputDecoration(labelText: 'E-posta'),
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      autofillHints: const [AutofillHints.username, AutofillHints.email],
      textInputAction: TextInputAction.next,
      validator: AccountValidators.email,
    );
  }
}
