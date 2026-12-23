import 'package:flutter/material.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/widgets/status_badge.dart';
import '../utils/date_formatter.dart';

/// Duyuru, haber ve etkinlik kartlarındaki kategori etiketi + tarih satırı.
class CategoryDateRow extends StatelessWidget {
  const CategoryDateRow({
    super.key,
    required this.category,
    required this.date,
    this.showTime = false,
  });

  final String category;
  final DateTime date;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusBadge(label: category),
        Text(
          showTime
              ? '${DateFormatter.long(date)} · ${DateFormatter.time(date)}'
              : DateFormatter.long(date),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
