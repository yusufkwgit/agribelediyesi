import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/utils/number_formatter.dart';
import '../../data/models/transport_card.dart';

/// Ulaşım kartı görünümünde kalan bakiye.
class CardBalance extends StatelessWidget {
  const CardBalance({super.key, required this.card});

  final TransportCard card;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kalan Bakiye',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
              const Icon(Icons.directions_bus, color: AppColors.white),
            ],
          ),
          Text(
            NumberFormatter.lira(card.balanceKurus),
            style: AppTextStyles.headlineLarge.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            TransportCard.formatNumber(card.number),
            style: AppTextStyles.numeric.copyWith(color: AppColors.white),
          ),
        ],
      ),
    );
  }
}
