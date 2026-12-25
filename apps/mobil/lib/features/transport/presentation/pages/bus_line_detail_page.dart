import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/repositories/bus_route_repository.dart';
import '../providers/bus_line_provider.dart';
import '../widgets/departures_card.dart';
import '../widgets/route_stops.dart';

/// Hattın yönüne ve gün türüne göre sefer saatleri ile durakları.
class BusLineDetailPage extends StatelessWidget {
  const BusLineDetailPage({super.key, required this.lineId});

  final String lineId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BusLineProvider>(
      create: (context) => BusLineProvider(
        busRouteRepository: context.read<BusRouteRepository>(),
        lineId: lineId,
      )..load(),
      child: const _BusLineDetailView(),
    );
  }
}

class _BusLineDetailView extends StatelessWidget {
  const _BusLineDetailView();

  @override
  Widget build(BuildContext context) {
    final BusLineProvider provider = context.watch<BusLineProvider>();
    final BusRoute? route = provider.data;

    return ModulePage(
      title: route?.name ?? 'Hat Detayı',
      subtitle: route == null ? 'Otobüs Güzergahları' : '${route.code} Hattı',
      fallbackRoute: AppRoutes.transport,
      onRefresh: provider.load,
      children: route == null || provider.errorMessage != null
          ? [
              ListStatus(
                isLoading: provider.isLoading,
                errorMessage: provider.errorMessage,
                emptyMessage: 'Hat bilgisi bulunmuyor.',
                onRetry: provider.load,
              ),
            ]
          : _buildRoute(context, provider, route),
    );
  }

  List<Widget> _buildRoute(
    BuildContext context,
    BusLineProvider provider,
    BusRoute route,
  ) {
    final BusDirection direction = provider.direction;
    final List<BusStop> stops = route.stopsOf(direction);
    final List<String> departures = route.departures(direction, provider.day);

    return [
      if (route.description case final String description) ...[
        Text(description, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.lg),
      ],
      if (route.directions.length > 1) ...[
        _Choice<BusDirection>(
          options: BusDirection.values,
          labelOf: (value) => value.label,
          selected: direction,
          onSelected: provider.selectDirection,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      InfoBar(
        label: route.directionTitle(direction),
        info: '${stops.length} durak',
      ),
      const SizedBox(height: AppSpacing.xl),
      const SectionHeader(title: 'Kalkış Saatleri'),
      const SizedBox(height: AppSpacing.md),
      _Choice<DayType>(
        options: DayType.values,
        labelOf: (value) => value.label,
        selected: provider.day,
        onSelected: provider.selectDay,
      ),
      const SizedBox(height: AppSpacing.md),
      if (departures.isEmpty)
        _Empty('${provider.day.label} için sefer bilgisi yok.')
      else
        DeparturesCard(times: departures),
      const SizedBox(height: AppSpacing.xl),
      const SectionHeader(title: 'Duraklar'),
      const SizedBox(height: AppSpacing.md),
      if (stops.isEmpty)
        const _Empty('Durak bilgisi henüz eklenmedi.')
      else
        RouteStops(stops: stops),
    ];
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.palette.textSecondary),
        ),
      );
}

/// Yan yana seçeneklerden biri.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final List<T> options;
  final String Function(T value) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
        segments: [
          for (final T option in options)
            ButtonSegment(value: option, label: Text(labelOf(option))),
        ],
        selected: {selected},
        showSelectedIcon: false,
        onSelectionChanged: (values) => onSelected(values.single),
        style: SegmentedButton.styleFrom(
          backgroundColor: context.palette.surface,
          foregroundColor: context.palette.textSecondary,
          selectedBackgroundColor: context.palette.accentContainer,
          selectedForegroundColor: context.palette.brandText,
          side: BorderSide(color: context.palette.border),
          textStyle: AppTextStyles.labelLarge,
        ),
      );
}
