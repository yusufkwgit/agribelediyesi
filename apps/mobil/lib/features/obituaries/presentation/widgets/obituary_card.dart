import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/obituary.dart';

/// İsim, mahalle, namaz/defin durumu, cami, mezarlık ve taziye bilgisi.
class ObituaryCard extends StatelessWidget {
  const ObituaryCard({super.key, required this.obituary});

  final Obituary obituary;

  static const double _maxBadgeWidth = 140;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${obituary.fullName} (${obituary.age})',
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxBadgeWidth),
                child: StatusBadge(label: obituary.status.label),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(obituary.neighborhood, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: Icons.mosque_outlined,
            text: '${obituary.mosque} · ${obituary.cemetery}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          _InfoRow(
            icon: Icons.home_outlined,
            text: 'Taziye: ${obituary.condolenceAddress}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.style});

  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: context.palette.accent),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}
