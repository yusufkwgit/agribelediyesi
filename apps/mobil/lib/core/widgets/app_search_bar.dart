import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../localization/app_language.dart';

/// Arama ikonu ve gönder butonu içeren ortak arama çubuğu.
class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
    super.key,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.initialValue = '',
    this.autofocus = false,
  });

  final String hintText;

  /// Çubuk açıldığında içinde yazan metin.
  final String initialValue;
  final bool autofocus;

  /// Metin her değiştiğinde çağrılır (anlık filtreleme için).
  final ValueChanged<String>? onChanged;

  /// Klavyeden veya butondan gönderildiğinde kırpılmış metinle çağrılır.
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.onSubmitted?.call(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: Icon(
          Icons.search,
          size: 20,
          color: palette.textSecondary,
        ),
        suffixIcon: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: IconButton(
            onPressed: _submit,
            tooltip: context.tr('Ara'),
            icon: const Icon(Icons.arrow_forward, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: palette.accentContainer,
              foregroundColor: palette.accent,
              fixedSize: const Size(32, 32),
              minimumSize: const Size(32, 32),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
