import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/app_card.dart';

/// Kalkış saatleri.
class DeparturesCard extends StatelessWidget {
  const DeparturesCard({super.key, required this.times});

  final List<String> times;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [for (final String time in times) _DepartureTime(time)],
        ),
      );
}

class _DepartureTime extends StatelessWidget {
  const _DepartureTime(this.time);

  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.palette.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        time,
        style: AppTextStyles.numeric.copyWith(
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}
