import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';

/// İhale ilanı satırı; dokununca ilan detayı açılır.
class TenderTile extends StatelessWidget {
  const TenderTile({super.key, required this.tender});

  final Tender tender;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime? tenderAt = tender.tenderAt;

    return AppCard(
      onTap: () => context.push(AppRoutes.tenderDetail(tender.id)),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBox(icon: Icons.gavel_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tender.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Yayın: ${DateFormatter.long(tender.publishedAt)}',
                  style: textTheme.bodySmall,
                ),
                if (tenderAt != null)
                  Text(
                    'İhale: ${DateFormatter.dateTime(tenderAt)}',
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: context.palette.textSecondary),
        ],
      ),
    );
  }
}
