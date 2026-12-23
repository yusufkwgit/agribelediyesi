import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../../../shared/utils/number_formatter.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/city_place.dart';
import '../../data/repositories/city_guide_repository.dart';
import '../providers/city_guide_provider.dart';
import '../widgets/city_place_sheet.dart';

/// Mahallelerimiz: aranabilir mahalle listesi.
class CityPlacesPage extends StatelessWidget {
  const CityPlacesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CityGuideProvider>(
      create: (context) => CityGuideProvider(
        cityGuideRepository: context.read<CityGuideRepository>(),
      )..load(),
      child: const _CityPlacesView(),
    );
  }
}

class _CityPlacesView extends StatelessWidget {
  const _CityPlacesView();

  @override
  Widget build(BuildContext context) {
    final CityGuideProvider provider = context.watch<CityGuideProvider>();
    final List<CityPlace> places = provider.visiblePlaces;

    return ModulePage(
      title: 'Mahallelerimiz',
      subtitle: "Ağrı'yı Tanıyın",
      children: [
        AppSearchBar(
          hintText: 'Mahalle ara...',
          onChanged: provider.searchPlaces,
        ),
        const SizedBox(height: AppSpacing.md),
        if (provider.errorMessage != null || places.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: provider.isSearching
                ? 'Aramanıza uygun mahalle bulunamadı.'
                : 'Mahalle bilgisi bulunmuyor.',
            onRetry: provider.load,
          )
        else
          for (final CityPlace place in places) ...[
            NavigationTile(
              icon: Icons.location_on_outlined,
              title: place.name,
              subtitle: switch (place.population) {
                final int population =>
                  'Nüfus: ${NumberFormatter.thousands(population)}',
                null => null,
              },
              onTap: () => CityPlaceSheet.show(context, place),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}
