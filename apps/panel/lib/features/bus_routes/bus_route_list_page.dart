import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'bus_route_repository.dart';

/// Aktif ve pasif otobüs hatları.
class BusRouteListPage extends StatefulWidget {
  const BusRouteListPage({super.key});

  @override
  State<BusRouteListPage> createState() => _BusRouteListPageState();
}

class _BusRouteListPageState extends State<BusRouteListPage> {
  late final BusRouteRepository _repository =
      context.read<BusRouteRepository>();

  List<AdminBusRouteSummary>? _items;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _repository.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final List<AdminBusRouteSummary> items = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(AdminBusRouteSummary item) async {
    if (!await confirmDelete(context, 'Hat', '${item.code} ${item.name}')) {
      return;
    }
    String message = 'Hat silindi.';
    try {
      await _repository.delete(item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdminBusRouteSummary> visible = [
      for (final AdminBusRouteSummary item in _items ?? const [])
        if (SearchText.normalize(
          '${item.code} ${item.name} ${item.startPoint} ${item.endPoint}',
        ).contains(_query))
          item,
    ];

    return PanelScaffold(
      title: 'Otobüs Hatları',
      section: PanelRoutes.busRoutes,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newBusRoute),
        icon: const Icon(Icons.add),
        label: const Text('Yeni hat'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Hat numarası veya adı ara…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _query = SearchText.normalize(value)),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (_items == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visible.isEmpty)
              StatusMessage(
                text: _items!.isEmpty
                    ? 'Henüz hat yok. İlk hattı ekleyin.'
                    : 'Aramanıza uygun hat bulunamadı.',
              )
            else
              for (final AdminBusRouteSummary item in visible)
                _RouteRow(item: item, onDelete: () => _delete(item)),
          ],
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.item, required this.onDelete});

  final AdminBusRouteSummary item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

    return PanelCard(
      onTap: () => context.go(PanelRoutes.busRoute(item.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.code} · ${item.name}',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${item.startPoint} – ${item.endPoint}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      item.isActive ? 'Aktif' : 'Pasif',
                      style: textTheme.bodySmall?.copyWith(
                        color:
                            item.isActive ? palette.success : palette.warning,
                      ),
                    ),
                    Text(
                      '${item.stopCount} durak · ${item.departureCount} sefer',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sil',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}
