import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/utils/calendar_launcher.dart';
import '../../../../shared/widgets/category_date_row.dart';
import '../../data/models/event.dart';

/// En yakın etkinliği görsel ve "Takvime Ekle" butonuyla öne çıkaran kart.
class FeaturedEventCard extends StatelessWidget {
  const FeaturedEventCard({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? imageAsset = event.imageAsset;

    return AppCard(
      onTap: () => context.push(AppRoutes.eventDetail(event.id)),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2,
            child: imageAsset != null
                ? Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  )
                : ColoredBox(
                    color: context.palette.accentContainer,
                    child: Icon(
                      Icons.event_outlined,
                      size: 48,
                      color: context.palette.accent,
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CategoryDateRow(
                  category: event.type,
                  date: event.startsAt,
                  showTime: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(event.title, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: context.palette.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(event.venue, style: textTheme.bodySmall),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () => CalendarLauncher.addEvent(
                    context,
                    title: event.title,
                    startsAt: event.startsAt,
                    location: event.venue,
                  ),
                  child: const Text('Takvime Ekle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
