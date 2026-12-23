import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/utils/phone_launcher.dart';

/// Belediye santrali ve su arıza hattı bilgisini gösteren şerit.
///
/// Karta dokunmak rehberi açar, sağdaki buton santrali arar.
class ContactStrip extends StatelessWidget {
  const ContactStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return AppCard(
      color: palette.surfaceLow,
      onTap: () => context.push(AppRoutes.contacts),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belediye Santral & Su Arıza',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppConstants.switchboardPhoneDisplay} · '
                  'Alo ${AppConstants.waterFaultPhone}',
                  style: AppTextStyles.numeric.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          IconButton(
            onPressed: () =>
                PhoneLauncher.call(context, AppConstants.switchboardPhone),
            tooltip: 'Belediye santralini ara',
            icon: const Icon(Icons.phone_in_talk_outlined, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: palette.surface,
              foregroundColor: palette.brandText,
              fixedSize: const Size(40, 40),
              side: BorderSide(color: palette.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
