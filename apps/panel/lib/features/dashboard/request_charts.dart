import 'dart:math';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'dashboard_repository.dart';

/// Günlük talep sayısı; üzerine gelinen veya dokunulan günün sayısı yazılır.
class DailyRequestChart extends StatelessWidget {
  const DailyRequestChart({super.key, required this.days});

  final List<DailyCount> days;

  static const double _height = 140;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextStyle? labelStyle = Theme.of(context).textTheme.bodySmall;
    final int highest = days.map((day) => day.count).fold(1, max);

    return Column(
      children: [
        SizedBox(
          height: _height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$highest', style: labelStyle),
                    Text('0', style: labelStyle),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: palette.border),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final DailyCount day in days)
                        Expanded(child: _bar(day, highest, palette.accent)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(DateFormatter.long(days.first.date), style: labelStyle),
            Text('Bugün', style: labelStyle),
          ],
        ),
      ],
    );
  }

  /// Dokunma alanı çubuk kadar değil, sütun yüksekliği kadardır.
  Widget _bar(DailyCount day, int highest, Color color) => Tooltip(
        message: '${DateFormatter.long(day.date)}: ${day.count} talep',
        triggerMode: TooltipTriggerMode.tap,
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: FractionallySizedBox(
            heightFactor: day.count / highest,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
          ),
        ),
      );
}

/// Taleplerin konulara dağılımı.
class RequestCategoryChart extends StatelessWidget {
  const RequestCategoryChart({super.key, required this.categories});

  /// Çoktan aza sıralı; boş olamaz.
  final List<CategoryCount> categories;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int highest = categories.first.count;

    return Column(
      children: [
        for (final CategoryCount item in categories)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: MergeSemantics(
              child: Row(
                children: [
                  SizedBox(
                    width: 140,
                    child: Text(
                      item.category.label,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: item.count / highest,
                        child: Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: context.palette.accent,
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${item.count}',
                      textAlign: TextAlign.end,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
