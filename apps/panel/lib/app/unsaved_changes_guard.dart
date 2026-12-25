import 'package:flutter/material.dart';

/// Kaydedilmemiş değişiklik varken sayfadan çıkmadan önce onay ister.
class UnsavedChangesGuard extends StatelessWidget {
  const UnsavedChangesGuard({
    super.key,
    required this.isDirty,
    required this.isSaving,
    required this.onLeave,
    required this.child,
  });

  final bool isDirty;
  final bool isSaving;
  final VoidCallback onLeave;
  final Widget child;

  Future<void> _confirm(BuildContext context) async {
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Değişiklikler kaydedilmedi'),
        content: const Text('Çıkarsanız yaptığınız değişiklikler kaybolur.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaydetmeden çık'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Düzenlemeye dön'),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) onLeave();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !isDirty && !isSaving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !isSaving) _confirm(context);
        },
        child: child,
      );
}
