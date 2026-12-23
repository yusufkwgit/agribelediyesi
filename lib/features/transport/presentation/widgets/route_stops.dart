import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/bus_line.dart';

/// Durakları kalkıştan varışa numaralı bir çizgi üzerinde gösterir.
class RouteStops extends StatelessWidget {
  const RouteStops({super.key, required this.stops});

  final List<BusStop> stops;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          for (final (int index, BusStop stop) in stops.indexed)
            _StopRow(
              order: index + 1,
              name: stop.name,
              isFirst: index == 0,
              isLast: index == stops.length - 1,
            ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.order,
    required this.name,
    required this.isFirst,
    required this.isLast,
  });

  static const double _markerSize = 28;

  final int order;
  final String name;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final bool isTerminal = isFirst || isLast;
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: _markerSize,
                height: _markerSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTerminal ? palette.brand : palette.accentContainer,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$order',
                  textScaler: TextScaler.noScaling,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isTerminal ? palette.onBrand : palette.accent,
                  ),
                ),
              ),
              if (!isLast)
                const Expanded(
                  child: SizedBox(
                    width: 2,
                    child: ColoredBox(color: AppColors.skyBlue),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: isLast ? 0 : AppSpacing.xl,
              ),
              child: Text(
                name,
                style: isTerminal ? textTheme.titleMedium : textTheme.bodyLarge,
              ),
            ),
          ),
          if (isTerminal) ...[
            const SizedBox(width: AppSpacing.sm),
            Align(
              alignment: Alignment.topCenter,
              child: StatusBadge(label: isFirst ? 'Kalkış' : 'Varış'),
            ),
          ],
        ],
      ),
    );
  }
}
