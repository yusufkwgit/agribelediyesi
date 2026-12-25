import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Geçici şifreyi gösterir. Şifre saklanmadığından yanlışlıkla kapanmasın diye
/// yalnızca düğmeyle kapanır.
Future<void> showTemporaryPassword(
  BuildContext context, {
  required String email,
  required String password,
}) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: _TemporaryPasswordDialog(email: email, password: password),
      ),
    );

class _TemporaryPasswordDialog extends StatefulWidget {
  const _TemporaryPasswordDialog({required this.email, required this.password});

  final String email;
  final String password;

  @override
  State<_TemporaryPasswordDialog> createState() =>
      _TemporaryPasswordDialogState();
}

class _TemporaryPasswordDialogState extends State<_TemporaryPasswordDialog> {
  bool _isCopied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.password));
    if (mounted) setState(() => _isCopied = true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Geçici şifre'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.email),
          const SizedBox(height: AppSpacing.md),
          SelectableText(
            widget.password,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Bu şifre bir daha gösterilmez. Kullanıcıya güvenli bir yoldan '
            'iletin; ilk girişte kendi şifresini belirleyecek.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _copy,
          child: Text(_isCopied ? 'Kopyalandı' : 'Kopyala'),
        ),
        FilledButton(
          // PopScope yalnızca geri tuşunu engeller.
          onPressed: () => Navigator.pop(context),
          child: const Text('Tamam'),
        ),
      ],
    );
  }
}
