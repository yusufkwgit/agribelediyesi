import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/widgets/category_date_row.dart';
import '../../../../shared/widgets/content_image.dart';
import 'event_info.dart';

/// En yakın etkinliği görsel ve "Takvime Ekle" butonuyla öne çıkaran kart.
class FeaturedEventCard extends StatelessWidget {
  const FeaturedEventCard({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ImageProvider? image = event.image;

    return AppCard(
      onTap: () => context.push(AppRoutes.eventDetail(event.id)),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2,
            child: image != null
                ? ContentImage(image: image)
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
                  category: event.category.label,
                  date: event.startsAt,
                  showTime: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(event.title, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                EventInfo(event: event),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
