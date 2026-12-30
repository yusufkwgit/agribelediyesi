import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app_card.dart';

import '../localization/app_language.dart';

/// Gösterilecek kayıt yokken listenin yerini alan durum görünümü:
/// hata (dokununca tekrar dener), yükleniyor veya boş liste mesajı.
class ListStatus extends StatelessWidget {
  const ListStatus({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.emptyMessage,
    required this.onRetry,
  });

  final bool isLoading;
  final String? errorMessage;
  final String emptyMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (errorMessage != null) {
      return AppCard(
        onTap: onRetry,
        child: Text(
          '${context.tr(errorMessage!)} '
          '${context.tr('Tekrar denemek için dokunun.')}',
          style: textTheme.bodyMedium,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : Text(
                emptyMessage,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
      ),
    );
  }
}
