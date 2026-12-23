import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Taleplerin belediyeye ulaşmadığını belirten uyarı. Gerçek sisteme
/// bağlanınca kaldırılmalıdır.
class PrototypeNotice extends StatelessWidget {
  const PrototypeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.warning),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: palette.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Prototip: Talepler belediyeye iletilmez. Gerçek bildirimleriniz '
              "için Alo 153'ü arayın.",
              style: AppTextStyles.labelMedium.copyWith(
                color: palette.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
