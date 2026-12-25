import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../core/widgets/navigation_tile.dart';
import '../providers/transport_provider.dart';

/// "Hatlar & Seferler" sekmesi: arama ve hat listesi.
class LinesSection extends StatelessWidget {
  const LinesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final TransportProvider provider = context.watch<TransportProvider>();
    final List<BusRouteSummary> routes = provider.visibleRoutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchBar(
          hintText: 'Hat veya durak ara...',
          onChanged: provider.search,
          onSubmitted: provider.search,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (provider.errorMessage != null || routes.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: provider.isSearching
                ? 'Aramanızla eşleşen hat bulunamadı.'
                : 'Hat bilgisi henüz eklenmedi.',
            onRetry: provider.load,
          )
        else
          for (final (int index, BusRouteSummary route) in routes.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            NavigationTile(
              icon: Icons.directions_bus_outlined,
              title: '${route.code} · ${route.name}',
              subtitle: '${route.startPoint} – ${route.endPoint}',
              onTap: () => context.push(AppRoutes.busLine(route.id)),
            ),
          ],
      ],
    );
  }
}
