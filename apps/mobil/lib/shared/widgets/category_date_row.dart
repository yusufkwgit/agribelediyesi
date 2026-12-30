import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../core/localization/app_language.dart';
import '../../core/widgets/status_badge.dart';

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
              ? context.language.dateTime(date)
              : context.language.date(date),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
