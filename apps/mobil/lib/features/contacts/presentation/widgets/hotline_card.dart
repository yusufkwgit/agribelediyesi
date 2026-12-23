import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../data/models/contact_entry.dart';

/// 7/24 hatlar için kısa numaralı kart. Dokununca arama ekranı açılır.
class HotlineCard extends StatelessWidget {
  const HotlineCard({super.key, required this.contact});

  final ContactEntry contact;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool highlighted = contact.isHighlighted;
    final String? subtitle = contact.subtitle;
    final Color? textColor = highlighted ? AppColors.white : null;

    return AppCard(
      color: highlighted ? context.palette.brand : null,
      onTap: () => PhoneLauncher.call(context, contact.phone),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconBox(
                icon: contact.icon,
                backgroundColor: highlighted
                    ? AppColors.white.withValues(alpha: 0.15)
                    : null,
                iconColor: highlighted ? AppColors.white : null,
              ),
              Text(
                contact.phone,
                style: AppTextStyles.numeric.copyWith(color: textColor),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            contact.title,
            style: textTheme.titleMedium?.copyWith(color: textColor),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(color: textColor),
            ),
          ],
        ],
      ),
    );
  }
}
