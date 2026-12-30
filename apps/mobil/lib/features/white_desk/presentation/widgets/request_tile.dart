import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/status_badge.dart';

/// "Taleplerim" listesindeki talep satırı.
class RequestTile extends StatelessWidget {
  const RequestTile({super.key, required this.request});

  final CitizenRequest request;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: () => context.push(
        AppRoutes.whiteDeskRequest(request.trackingCode),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconBox(icon: request.category.icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(request.category.label),
                    style: textTheme.titleMedium),
                Text(
                  request.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                Text(
                  '${request.trackingCode} · '
                  '${context.language.date(request.createdAt)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          RequestStatusBadge(status: request.status),
        ],
      ),
    );
  }
}

/// Talep durumu etiketi; çözülen yeşil, reddedilen gri görünür.
class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      RequestStatus.cozuldu => StatusBadge(
          label: context.tr(status.label),
          backgroundColor: AppColors.success,
          foregroundColor: AppColors.white,
        ),
      RequestStatus.reddedildi => StatusBadge(
          label: context.tr(status.label),
          backgroundColor: context.palette.surfaceHigh,
          foregroundColor: context.palette.textSecondary,
        ),
      _ => StatusBadge(label: context.tr(status.label)),
    };
  }
}
