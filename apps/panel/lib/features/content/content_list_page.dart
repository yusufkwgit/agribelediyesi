import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'admin_content.dart';
import 'content_repository.dart';
import 'content_type.dart';

enum _StatusFilter {
  all('Tümü'),
  published('Yayında'),
  draft('Taslak');

  const _StatusFilter(this.label);

  final String label;

  bool matches(AdminContent item) => switch (this) {
        all => true,
        published => item.isPublished,
        draft => !item.isPublished,
      };
}

class ContentListPage extends StatefulWidget {
  const ContentListPage({super.key, required this.type});

  final ContentType type;

  @override
  State<ContentListPage> createState() => _ContentListPageState();
}

class _ContentListPageState extends State<ContentListPage> {
  ContentType get _type => widget.type;
  late final ContentRepository _repository = context.read<ContentRepository>();

  List<AdminContent>? _items;
  String? _error;
  String _query = '';
  _StatusFilter _filter = _StatusFilter.all;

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
      final List<AdminContent> items = await _repository.fetchAll(_type);
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(AdminContent item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_type.singular} silinsin mi?'),
        content: Text('“${item.title}” kalıcı olarak silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    String message = '${_type.singular} silindi.';
    try {
      await _repository.delete(_type, item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdminContent> visible = [
      for (final AdminContent item in _items ?? const [])
        if (_filter.matches(item) &&
            SearchText.normalize(
              '${item.title} ${item.summary} ${item.schedule?.venue ?? ''} '
              '${item.tender?.number ?? ''}',
            ).contains(_query))
          item,
    ];

    return PanelScaffold(
      title: _type.plural,
      section: _type.route,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newItem(_type)),
        icon: const Icon(Icons.add),
        label: Text('Yeni ${_type.singularLower}'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: '${_type.plural} içinde ara…',
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _query = SearchText.normalize(value)),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final _StatusFilter filter in _StatusFilter.values)
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: filter == _filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
              ],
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
                    ? 'Henüz ${_type.singularLower} yok. İlk kaydı ekleyin.'
                    : 'Aramanıza uygun kayıt bulunamadı.',
              )
            else
              for (final AdminContent item in visible)
                _ContentRow(
                  type: _type,
                  item: item,
                  onDelete: () => _delete(item),
                ),
          ],
        ),
      ),
    );
  }
}

class _ContentRow extends StatelessWidget {
  const _ContentRow({
    required this.type,
    required this.item,
    required this.onDelete,
  });

  final ContentType type;
  final AdminContent item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final EventSchedule? schedule = item.schedule;
    final DateTime? publishedAt = item.publishedAt;
    final DateTime? tenderAt = item.tender?.tenderAt;
    final String? detail = tenderAt != null
        ? 'İhale: ${DateFormatter.dateTime(tenderAt)}'
        : type.categories[item.category] ?? item.category;
    final String date = schedule != null
        ? DateFormatter.range(schedule.startsAt, schedule.endsAt)
        : DateFormatter.long(
            item.isPublished && publishedAt != null
                ? publishedAt
                : item.updatedAt,
          );
    final (String label, Color color) = switch (item) {
      AdminContent(isPublished: false) => ('Taslak', palette.warning),
      AdminContent(isPast: true) => ('Geçmiş', palette.textSecondary),
      _ => ('Yayında', palette.success),
    };

    return PanelCard(
      onTap: () => context.go(PanelRoutes.item(type, item.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    if (detail != null)
                      Text(detail, style: textTheme.bodySmall),
                    Text(
                      '$label · $date',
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
