import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../data/models/contact_entry.dart';

/// Birim adı ve numarası. Satıra dokununca arama ekranı açılır.
class ContactTile extends StatelessWidget {
  const ContactTile({super.key, required this.contact});

  final ContactEntry contact;

  @override
  Widget build(BuildContext context) {
    final bool highlighted = contact.isHighlighted;

    return AppCard(
      onTap: () => PhoneLauncher.call(context, contact.phone),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  contact.phone,
                  style: AppTextStyles.numeric.copyWith(
                    color: context.palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          IconBox(
            icon: contact.icon,
            backgroundColor: highlighted ? AppColors.error : null,
            iconColor: highlighted ? AppColors.white : null,
          ),
        ],
      ),
    );
  }
}
