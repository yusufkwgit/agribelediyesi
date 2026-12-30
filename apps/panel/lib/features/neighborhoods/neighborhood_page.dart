import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'neighborhood_repository.dart';
import 'road_status_editor.dart';

/// Mahallelerin yol durumu ile su kesintisi ve kış uyarıları.
class NeighborhoodPage extends StatefulWidget {
  const NeighborhoodPage({super.key});

  @override
  State<NeighborhoodPage> createState() => _NeighborhoodPageState();
}

class _NeighborhoodPageState extends State<NeighborhoodPage> {
  late final NeighborhoodRepository _repository =
      context.read<NeighborhoodRepository>();

  bool _showsNotices = false;
  List<AdminRoad>? _roads;
  List<NeighborhoodNotice>? _notices;
  String? _error;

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
      final List<AdminRoad> roads = await _repository.fetchRoads();
      final List<NeighborhoodNotice> notices = await _repository.fetchNotices();
      if (!mounted) return;
      setState(() {
        _roads = roads;
        _notices = notices;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(NeighborhoodNotice item) async {
    final String kind = item.kind?.label ?? 'Kayıt';
    if (!await confirmDelete(context, kind, item.message)) return;
    String message = '$kind silindi.';
    try {
      await _repository.deleteNotice(item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdminRoad>? roads = _roads;
    final List<NeighborhoodNotice>? notices = _notices;

    return PanelScaffold(
      title: 'Mahalle Durumu',
      section: PanelRoutes.neighborhoods,
      floatingActionButton: _showsNotices
          ? FloatingActionButton.extended(
              onPressed: () => context.go(PanelRoutes.newNotice),
              icon: const Icon(Icons.add),
              label: const Text('Yeni kesinti / uyarı'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Yol ve kar')),
                ButtonSegment(value: true, label: Text('Kesinti ve uyarı')),
              ],
              selected: {_showsNotices},
              onSelectionChanged: (value) =>
                  setState(() => _showsNotices = value.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (roads == null || notices == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!_showsNotices)
              RoadStatusEditor(roads: roads)
            else if (notices.isEmpty)
              const StatusMessage(
                text: 'Su kesintisi veya kış uyarısı girilmemiş.',
              )
            else
              for (final NeighborhoodNotice item in notices)
                _NoticeRow(item: item, onDelete: () => _delete(item)),
          ],
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.item, required this.onDelete});

  final NeighborhoodNotice item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final DateTime now = TurkeyTime.now();
    final (String label, Color color) = !now.isBefore(item.visibleUntil)
        ? ('Sona erdi', palette.textSecondary)
        : now.isBefore(item.startsAt)
            ? ('Planlandı', palette.accent)
            : now.isBefore(item.endsAt)
                ? ('Yayında', palette.success)
                : ('Süresi geçti, hâlâ görünüyor', palette.warning);

    return PanelCard(
      onTap: () => context.go(PanelRoutes.notice(item.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.message, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    if (item.kind case final NoticeKind kind) kind.label,
                    item.isCityWide
                        ? 'Bütün şehir'
                        : item.neighborhoods.join(', '),
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      DateFormatter.range(item.startsAt, item.endsAt),
                      style: textTheme.bodySmall,
                    ),
                    Text(
                      label,
                      style: textTheme.bodySmall?.copyWith(color: color),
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
