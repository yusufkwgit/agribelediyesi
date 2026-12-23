import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../shared/widgets/category_date_row.dart';
import '../../data/models/announcement.dart';

/// Kategori, tarih, başlık ve isteğe bağlı özet içeren duyuru satırı.
class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({
    super.key,
    required this.announcement,
    this.showSummary = false,
  });

  final Announcement announcement;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: () => context.push(AppRoutes.announcementDetail(announcement.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryDateRow(
                  category: announcement.category.label,
                  date: announcement.publishedAt,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(announcement.title, style: textTheme.titleMedium),
                if (showSummary) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(announcement.summary, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Icon(
            Icons.chevron_right,
            size: 20,
            color: context.palette.textSecondary,
          ),
        ],
      ),
    );
  }
}
