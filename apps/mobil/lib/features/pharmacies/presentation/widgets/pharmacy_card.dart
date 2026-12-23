import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/utils/map_launcher.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../data/models/pharmacy.dart';

/// Eczane bilgisi ile arama ve yol tarifi butonlarını içeren kart.
class PharmacyCard extends StatelessWidget {
  const PharmacyCard({super.key, required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBox(icon: Icons.local_pharmacy_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pharmacy.name, style: textTheme.titleMedium),
                    Text(
                      pharmacy.phone,
                      style: AppTextStyles.numeric.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (pharmacy.isOpen) ...[
                const SizedBox(width: AppSpacing.sm),
                const StatusBadge(
                  label: 'Açık',
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.white,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(pharmacy.address, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => MapLauncher.openDirections(
                    context,
                    destination: '${pharmacy.name}, ${pharmacy.address}',
                  ),
                  icon: const Icon(Icons.directions_outlined, size: 16),
                  label: const Text('Yol Tarifi'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => PhoneLauncher.call(context, pharmacy.phone),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accentContainer,
                    foregroundColor: palette.accent,
                  ),
                  icon: const Icon(Icons.call, size: 16),
                  label: const Text('Eczaneyi Ara'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
