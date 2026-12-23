import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/info_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../data/models/bus_line.dart';
import '../../data/repositories/transport_repository.dart';
import '../providers/bus_line_provider.dart';
import '../widgets/route_stops.dart';
import '../widgets/sample_data_note.dart';

/// Seçilen hattın durak sırasını gösteren detay ekranı.
class BusLineDetailPage extends StatelessWidget {
  const BusLineDetailPage({super.key, required this.lineId});

  final String lineId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BusLineProvider>(
      create: (context) => BusLineProvider(
        transportRepository: context.read<TransportRepository>(),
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
    final BusLine? line = provider.data;

    return ModulePage(
      title: line?.name ?? 'Hat Detayı',
      subtitle: line == null ? 'Otobüs Güzergahları' : '${line.code} Hattı',
      fallbackRoute: AppRoutes.transport,
      onRefresh: provider.load,
      children: [
        if (line == null || provider.errorMessage != null)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Hat bilgisi bulunmuyor.',
            onRetry: provider.load,
          )
        else ...[
          InfoBar(
            label: '${line.stops.length} durak',
            info: 'Yaklaşık ${line.durationMinutes} dk',
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Güzergah'),
          const SizedBox(height: AppSpacing.md),
          RouteStops(stops: line.stops),
          const SampleDataNote(),
        ],
      ],
    );
  }
}
