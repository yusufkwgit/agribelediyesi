import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../data/models/citizen_request.dart';

/// "Taleplerim" listesindeki talep satırı.
class RequestTile extends StatelessWidget {
  const RequestTile({super.key, required this.request});

  final CitizenRequest request;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final RequestDetails details = request.details;

    return AppCard(
      onTap: () => context.push(
        AppRoutes.whiteDeskRequest(request.trackingNumber),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconBox(icon: details.category.icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(details.category.label, style: textTheme.titleMedium),
                Text(
                  details.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                Text(
                  '${request.trackingNumber} · '
                  '${DateFormatter.long(request.createdAt)}',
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

/// Talep durumu etiketi; çözülen talepler yeşildir.
class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    return status == RequestStatus.resolved
        ? StatusBadge(
            label: status.label,
            backgroundColor: AppColors.success,
            foregroundColor: AppColors.white,
          )
        : StatusBadge(label: status.label);
  }
}
