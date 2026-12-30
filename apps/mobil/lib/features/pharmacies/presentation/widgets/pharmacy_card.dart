import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/utils/map_launcher.dart';
import '../../../../shared/utils/phone_launcher.dart';

/// Eczane bilgisi ile arama ve yol tarifi butonlarını içeren kart.
class PharmacyCard extends StatelessWidget {
  const PharmacyCard({
    super.key,
    required this.pharmacy,
    required this.isOpen,
  });

  final Pharmacy pharmacy;

  /// Nöbet şu an sürüyor.
  final bool isOpen;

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
              if (isOpen) ...[
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(
                  label: context.tr('Açık'),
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
                  label: Text(context.tr('Yol Tarifi')),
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
                  label: Text(context.tr('Eczaneyi Ara')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
