import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/utils/phone_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../../announcements/data/repositories/announcement_repository.dart';
import '../../../application_guides/data/repositories/application_guide_repository.dart';
import '../../../city_guide/data/repositories/city_guide_repository.dart';
import '../../../events/data/repositories/event_repository.dart';
import '../../../news/data/repositories/news_repository.dart';
import '../../../obituaries/data/repositories/obituary_repository.dart';
import '../../../pharmacies/data/repositories/pharmacy_repository.dart';
import '../../../tenders/data/repositories/tender_repository.dart';
import '../../../transport/data/repositories/bus_route_repository.dart';
import '../../data/models/search_result.dart';
import '../../data/repositories/search_repository.dart';
import '../providers/search_provider.dart';
import '../widgets/search_result_tile.dart';

/// Uygulama içi arama ekranı. Ana sayfadaki arama çubuğundan açılır.
class SearchPage extends StatelessWidget {
  const SearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SearchProvider>(
      create: (context) => SearchProvider(
        searchRepository: LocalSearchRepository(
          announcementRepository: context.read<AnnouncementRepository>(),
          applicationGuideRepository:
              context.read<ApplicationGuideRepository>(),
          cityGuideRepository: context.read<CityGuideRepository>(),
          eventRepository: context.read<EventRepository>(),
          newsRepository: context.read<NewsRepository>(),
          obituaryRepository: context.read<ObituaryRepository>(),
          pharmacyRepository: context.read<PharmacyRepository>(),
          busRouteRepository: context.read<BusRouteRepository>(),
          tenderRepository: context.read<TenderRepository>(),
        ),
      )..search(initialQuery),
      child: _SearchView(initialQuery: initialQuery),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView({required this.initialQuery});

  final String initialQuery;

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  /// Öneriye dokununca arama çubuğu yeni metinle yeniden kurulur.
  int _barVersion = 0;
  late String _barText = widget.initialQuery;

  static const List<String> _suggestions = [
    'Su faturası',
    'Nöbetçi eczane',
    'Otobüs',
    'Duyuru',
    'Beyaz Masa',
    'Vefat',
  ];

  void _applySuggestion(String text) {
    setState(() {
      _barText = text;
      _barVersion++;
    });
    context.read<SearchProvider>().search(text);
  }

  @override
  Widget build(BuildContext context) {
    final SearchProvider provider = context.watch<SearchProvider>();
    final Map<SearchCategory, List<SearchResult>> groups = provider.grouped;

    return ModulePage(
      title: 'Arama',
      subtitle: 'Hizmet, duyuru, hat, telefon ve daha fazlası',
      fallbackRoute: AppRoutes.home,
      children: [
        AppSearchBar(
          key: ValueKey(_barVersion),
          hintText: 'Hizmet, fatura veya duyuru ara...',
          initialValue: _barText,
          autofocus: widget.initialQuery.isEmpty && _barVersion == 0,
          onChanged: provider.search,
          onSubmitted: provider.search,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (provider.query.isEmpty)
          _Suggestions(items: _suggestions, onSelected: _applySuggestion)
        // Yazarken önceki sonuçlar, yenisi gelene kadar ekranda kalır.
        else if (provider.errorMessage != null ||
            (provider.isLoading && groups.isEmpty))
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: '',
            onRetry: () => provider.search(provider.query),
          )
        else if (groups.isEmpty)
          _NoResults(query: provider.query)
        else ...[
          Text(
            '"${provider.query}" için ${provider.results.length} sonuç',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          for (final MapEntry<SearchCategory, List<SearchResult>> group
              in groups.entries) ...[
            const SizedBox(height: AppSpacing.lg),
            SectionHeader(title: '${group.key.label} (${group.value.length})'),
            const SizedBox(height: AppSpacing.sm),
            for (final SearchResult result in group.value)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: SearchResultTile(result: result),
              ),
          ],
        ],
      ],
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.items, required this.onSelected});

  final List<String> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sık arananlar', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final String item in items)
              ActionChip(
                label: Text(item),
                onPressed: () => onSelected(item),
                backgroundColor: palette.surface,
                side: BorderSide(color: palette.border),
                labelStyle: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: palette.textPrimary),
                shape: const StadiumBorder(),
              ),
          ],
        ),
      ],
    );
  }
}

/// Sonuç yoksa Beyaz Masa hattına yönlendirir.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '"$query" için sonuç bulunamadı.',
          style: textTheme.bodyMedium?.copyWith(
            color: context.palette.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          onTap: () => PhoneLauncher.call(context, AppConstants.whiteDeskPhone),
          child: Row(
            children: [
              const IconBox(icon: Icons.support_agent),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Alo ${AppConstants.whiteDeskPhone} Beyaz Masa'yı arayın",
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      'Aradığınızı bulamadıysanız size yardımcı olalım.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
