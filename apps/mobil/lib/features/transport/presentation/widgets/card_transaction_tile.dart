import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/utils/number_formatter.dart';
import '../../data/models/transport_card.dart';

/// Biniş veya yükleme hareketi satırı.
class CardTransactionTile extends StatelessWidget {
  const CardTransactionTile({super.key, required this.transaction});

  final CardTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isTopUp = transaction.type == CardTransactionType.topUp;
    final String amount = NumberFormatter.lira(transaction.amountKurus);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconBox(icon: isTopUp ? Icons.add_card : Icons.directions_bus),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTopUp ? 'Yükleme' : 'Biniş',
                  style: textTheme.titleMedium,
                ),
                Text(transaction.description, style: textTheme.bodySmall),
                Text(
                  '${DateFormatter.long(transaction.date)} · '
                  '${DateFormatter.time(transaction.date)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            isTopUp ? '+$amount' : '-$amount',
            style: AppTextStyles.numeric.copyWith(
              color: isTopUp
                  ? context.palette.success
                  : context.palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
