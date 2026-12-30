import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../localization/app_language.dart';
import '../constants/app_constants.dart';
import 'app_logo.dart';

/// Modül sayfalarının üst çubuğu: geri butonu, başlık ve belediye logosu.
class ModuleHeader extends StatelessWidget {
  const ModuleHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.subtitle = AppConstants.appName,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: context.tr('Geri'),
            icon: const Icon(Icons.arrow_back, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: palette.surface,
              foregroundColor: palette.textPrimary,
              fixedSize: const Size(40, 40),
              side: BorderSide(color: palette.border),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: textTheme.titleLarge),
                ),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const AppLogo(size: 40),
        ],
      ),
    );
  }
}
