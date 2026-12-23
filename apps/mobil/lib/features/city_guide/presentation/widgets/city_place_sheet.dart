import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../shared/utils/number_formatter.dart';
import '../../data/models/city_place.dart';

/// Mahalle adı ve nüfusunu gösteren alt pencere.
class CityPlaceSheet extends StatelessWidget {
  const CityPlaceSheet({super.key, required this.place});

  final CityPlace place;

  static Future<void> show(BuildContext context, CityPlace place) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => CityPlaceSheet(place: place),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int? population = place.population;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(place.name, style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const IconBox(icon: Icons.groups_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nüfus', style: textTheme.bodySmall),
                      Text(
                        population == null
                            ? 'Nüfus bilgisi henüz eklenmedi.'
                            : '${NumberFormatter.thousands(population)} kişi',
                        style: population == null
                            ? textTheme.bodyMedium
                            : textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
