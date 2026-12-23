import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../../data/models/bus_line.dart';
import '../providers/transport_provider.dart';
import 'sample_data_note.dart';

/// "Hatlar & Güzergah" sekmesi: arama ve hat listesi.
class LinesSection extends StatelessWidget {
  const LinesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final TransportProvider provider = context.watch<TransportProvider>();
    final List<BusLine> lines = provider.visibleLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchBar(
          hintText: 'Hat veya durak ara...',
          onChanged: provider.search,
          onSubmitted: provider.search,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (provider.errorMessage != null || lines.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Aramanızla eşleşen hat bulunamadı.',
            onRetry: provider.load,
          )
        else ...[
          for (final (int index, BusLine line) in lines.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            NavigationTile(
              icon: Icons.directions_bus_outlined,
              title: line.name,
              subtitle: '${line.code} · ${line.stops.length} durak · '
                  'Yaklaşık ${line.durationMinutes} dk',
              onTap: () => context.push(AppRoutes.busLine(line.id)),
            ),
          ],
          const SampleDataNote(),
        ],
      ],
    );
  }
}
