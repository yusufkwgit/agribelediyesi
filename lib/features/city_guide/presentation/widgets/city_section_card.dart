import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/models/city_image.dart';
import '../../data/models/city_topic.dart';
import 'city_image_tile.dart';

/// Alt başlık, görsel, kısa paragraf ve maddelerden oluşan okuma kartı.
class CitySectionCard extends StatelessWidget {
  const CitySectionCard({super.key, required this.section});

  final CitySection section;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              section.heading,
              style: textTheme.titleMedium?.copyWith(
                color: context.palette.brandText,
              ),
            ),
          ),
          for (final CityImage image in section.images) ...[
            const SizedBox(height: AppSpacing.md),
            CityImageTile(image: image),
          ],
          for (final String paragraph in section.paragraphs) ...[
            const SizedBox(height: AppSpacing.md),
            Text(paragraph, style: textTheme.bodyLarge),
          ],
          for (final String item in section.items) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•',
                  style: textTheme.bodyLarge?.copyWith(
                    color: context.palette.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(item, style: textTheme.bodyLarge)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
