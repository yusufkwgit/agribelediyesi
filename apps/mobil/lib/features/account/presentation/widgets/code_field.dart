import 'dart:async';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account_form.dart';

/// E-postaya gelen 6 haneli kod ve yeniden isteme düğmesi.
class CodeField extends StatefulWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.email,
    required this.onResend,
  });

  final TextEditingController controller;
  final String email;
  final Future<void> Function() onResend;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  /// Sunucu daha sık kod göndermez.
  static const Duration _cooldown = Duration(minutes: 1);

  Timer? _timer;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _canResend = false;
    _timer?.cancel();
    _timer = Timer(_cooldown, () => setState(() => _canResend = true));
  }

  Future<void> _resend() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(_startCooldown);
    String message = 'Yeni kod istendi. Gelmezse spam klasörüne bakın.';
    try {
      await widget.onResend();
    } on ApiException catch (error) {
      message = error.message;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.email} adresine 6 haneli bir kod gönderdik. '
          'Kod 10 dakika geçerlidir.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        TextFormField(
          key: const ValueKey<String>('account-code'),
          controller: widget.controller,
          decoration: const InputDecoration(
            labelText: 'Doğrulama kodu',
            counterText: '',
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          validator: AccountValidators.code,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _canResend ? _resend : null,
            child: Text(
              _canResend
                  ? 'Yeni kod gönder'
                  : 'Yeni kod 1 dakika sonra istenebilir',
            ),
          ),
        ),
      ],
    );
  }
}
