import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/icon_box.dart';
import '../../../core/widgets/list_status.dart';
import '../../../core/widgets/navigation_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../../../shared/widgets/module_page.dart';
import '../../city_guide/data/models/city_place.dart';
import '../../city_guide/data/repositories/city_guide_repository.dart';
import '../../city_guide/presentation/providers/city_guide_provider.dart';
import 'my_neighborhood_provider.dart';
import 'status_style.dart';

/// Seçilen mahallenin yol durumu, su kesintileri ve kış uyarıları. Mahalle
/// seçilmemişse veya değiştirilecekse mahalle listesini gösterir.
class MyNeighborhoodPage extends StatefulWidget {
  const MyNeighborhoodPage({super.key});

  @override
  State<MyNeighborhoodPage> createState() => _MyNeighborhoodPageState();
}

class _MyNeighborhoodPageState extends State<MyNeighborhoodPage> {
  bool _isChoosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MyNeighborhoodProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final MyNeighborhoodProvider provider =
        context.watch<MyNeighborhoodProvider>();
    final String? selected = provider.selected;

    if (selected == null || _isChoosing) {
      return ModulePage(
        title: context.tr('Mahallem'),
        subtitle: context.tr('Mahallenizi seçin'),
        fallbackRoute: AppRoutes.home,
        children: [
          _NeighborhoodChooser(
            selected: selected,
            onSelected: (name) {
              setState(() => _isChoosing = false);
              provider.select(name);
            },
          ),
        ],
      );
    }

    return ModulePage(
      title: context.tr('Mahallem'),
      subtitle: selected,
      fallbackRoute: AppRoutes.home,
      onRefresh: provider.load,
      children: [
        NavigationTile(
          icon: Icons.holiday_village_outlined,
          title: selected,
          subtitle: context.tr('Mahalleyi değiştir'),
          onTap: () => setState(() => _isChoosing = true),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (provider.errorMessage != null || provider.data == null)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: '',
            onRetry: provider.load,
          )
        else ...[
          SectionHeader(title: context.tr('Kar ve Yol Durumu')),
          const SizedBox(height: AppSpacing.sm),
          if (provider.road case final RoadStatus road)
            _InfoCard(
              icon: roadIcon(road.state!),
              color: roadColor(road.state!, context.palette),
              title: context.tr(road.state!.label),
              message: road.note,
              updatedAt: road.updatedAt,
            )
          else
            _EmptyText(context.tr('Güncel yol bilgisi girilmemiş.')),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.tr('Kesinti ve Uyarılar')),
          const SizedBox(height: AppSpacing.sm),
          if (provider.notices.isEmpty)
            _EmptyText(context.tr('Girilmiş kesinti veya uyarı yok.')),
          for (final NeighborhoodNotice notice in provider.notices)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _InfoCard(
                icon: noticeIcon(notice.kind),
                color: context.palette.accent,
                title: context.tr(notice.kind?.label ?? 'Bilgi'),
                message: notice.message,
                timing: noticeTiming(notice, context.language),
                updatedAt: notice.updatedAt,
              ),
            ),
        ],
      ],
    );
  }
}

class _NeighborhoodChooser extends StatelessWidget {
  const _NeighborhoodChooser({
    required this.selected,
    required this.onSelected,
  });

  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CityGuideProvider>(
      create: (context) => CityGuideProvider(
        cityGuideRepository: context.read<CityGuideRepository>(),
      )..load(),
      child: Consumer<CityGuideProvider>(
        builder: (context, guide, _) => guide.visiblePlaces.isEmpty
            ? ListStatus(
                isLoading: guide.isLoading,
                errorMessage: guide.errorMessage,
                emptyMessage: '',
                onRetry: guide.load,
              )
            : Column(
                children: [
                  for (final CityPlace place in guide.visiblePlaces)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        onTap: () => onSelected(place.name),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                place.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (place.name == selected)
                              Icon(Icons.check, color: context.palette.accent),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.updatedAt,
    this.message,
    this.timing,
  });

  final IconData icon;
  final Color color;
  final String title;

  /// Belediyenin yazdığı metin; çevrilmez.
  final String? message;
  final String? timing;
  final DateTime updatedAt;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: icon, iconColor: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(color: color),
                ),
                if (message case final String message) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: textTheme.bodyMedium),
                ],
                if (timing case final String timing) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(timing, style: textTheme.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(
                    'Son güncelleme: {zaman}',
                    {'zaman': context.language.dateTime(updatedAt)},
                  ),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium);
}
