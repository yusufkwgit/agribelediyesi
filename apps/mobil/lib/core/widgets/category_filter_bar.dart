import 'package:flutter/material.dart';

import '../constants/app_dimens.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// Yatay kaydırılabilir filtre çubuğu. [showAll] açıkken başa "Tümü" eklenir;
/// [selected] `null` olduğunda "Tümü" seçilidir.
class CategoryFilterBar<T extends Object> extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    this.showAll = true,
  });

  final List<T> options;
  final String Function(T option) labelOf;
  final T? selected;
  final ValueChanged<T?> onSelected;
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          if (showAll) _buildChip(palette, 'Tümü', null),
          for (final (int index, T option) in options.indexed) ...[
            if (showAll || index > 0) const SizedBox(width: AppSpacing.sm),
            _buildChip(palette, labelOf(option), option),
          ],
        ],
      ),
    );
  }

  Widget _buildChip(AppPalette palette, String label, T? value) {
    final bool isSelected = value == selected;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      showCheckmark: false,
      labelStyle: AppTextStyles.labelMedium.copyWith(
        color: isSelected ? palette.onBrand : palette.textSecondary,
      ),
      backgroundColor: palette.surface,
      selectedColor: palette.brand,
      side: BorderSide(color: isSelected ? palette.brand : palette.border),
      shape: const StadiumBorder(),
    );
  }
}
