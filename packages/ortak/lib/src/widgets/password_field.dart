import 'package:flutter/material.dart';

/// Göster/gizle düğmeli şifre alanı.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.helperText,
    this.autofillHint = AutofillHints.password,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final String? helperText;
  final String autofillHint;

  /// Verilmezse klavye sonraki alana geçer.
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isVisible = false;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onSubmitted = widget.onSubmitted;

    return TextFormField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixIcon: IconButton(
          tooltip: _isVisible ? 'Şifreyi gizle' : 'Şifreyi göster',
          icon: Icon(
            _isVisible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: () => setState(() => _isVisible = !_isVisible),
        ),
      ),
      obscureText: !_isVisible,
      autofillHints: [widget.autofillHint],
      textInputAction:
          onSubmitted == null ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      validator: widget.validator,
    );
  }
}
