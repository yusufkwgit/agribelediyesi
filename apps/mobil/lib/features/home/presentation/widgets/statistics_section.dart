import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/utils/number_formatter.dart';
import '../../data/home_content.dart';
import '../../data/models/municipality_stat.dart';

/// Ana sayfanın en altındaki "Rakamlarla Belediyemiz" alanı.
class StatisticsSection extends StatelessWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context) {
    const List<MunicipalityStat> stats = HomeContent.statistics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: context.tr('Rakamlarla Belediyemiz')),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(child: _StatCard(stat: stats[i])),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});

  final MunicipalityStat stat;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String value = NumberFormatter.thousands(stat.value);

    return Semantics(
      label: '$value ${context.tr(stat.label)}',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            IconBox(icon: stat.icon, size: 36, iconSize: 20),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: textTheme.headlineMedium?.copyWith(
                color: context.palette.brandText,
              ),
            ),
            Text(
              context.tr(stat.label),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
