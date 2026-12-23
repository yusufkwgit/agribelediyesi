import 'package:flutter/material.dart';

import '../constants/app_dimens.dart';
import '../theme/app_palette.dart';
import 'app_card.dart';

/// Liste üstünde kalın tarih ve kısa bilgi gösteren gri şerit.
class InfoBar extends StatelessWidget {
  const InfoBar({super.key, required this.label, required this.info});

  final String label;
  final String info;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      color: context.palette.surfaceLow,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: context.palette.textPrimary,
            ),
          ),
          Text(info, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
