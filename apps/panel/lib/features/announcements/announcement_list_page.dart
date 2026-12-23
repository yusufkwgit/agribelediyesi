import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import 'admin_announcement.dart';
import 'admin_announcement_repository.dart';

enum _StatusFilter {
  all('Tümü'),
  published('Yayında'),
  draft('Taslak');

  const _StatusFilter(this.label);

  final String label;

  bool matches(AdminAnnouncement item) => switch (this) {
        all => true,
        published => item.isPublished,
        draft => !item.isPublished,
      };
}

class AnnouncementListPage extends StatefulWidget {
  const AnnouncementListPage({super.key});

  @override
  State<AnnouncementListPage> createState() => _AnnouncementListPageState();
}

class _AnnouncementListPageState extends State<AnnouncementListPage> {
  late final AdminAnnouncementRepository _repository =
      context.read<AdminAnnouncementRepository>();

  List<AdminAnnouncement>? _items;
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
      final List<AdminAnnouncement> items = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(AdminAnnouncement item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duyuru silinsin mi?'),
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
    String message = 'Duyuru silindi.';
    try {
      await _repository.delete(item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdminAnnouncement> visible = [
      for (final AdminAnnouncement item in _items ?? const [])
        if (_filter.matches(item) &&
            SearchText.normalize('${item.title} ${item.summary}')
                .contains(_query))
          item,
    ];

    return PanelScaffold(
      title: 'Duyurular',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/duyurular/yeni'),
        icon: const Icon(Icons.add),
        label: const Text('Yeni duyuru'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Duyuru ara…',
                prefixIcon: Icon(Icons.search),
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
                    ? 'Henüz duyuru yok. İlk duyuruyu ekleyin.'
                    : 'Aramanıza uygun duyuru bulunamadı.',
              )
            else
              for (final AdminAnnouncement item in visible)
                _AnnouncementRow(item: item, onDelete: () => _delete(item)),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementRow extends StatelessWidget {
  const _AnnouncementRow({required this.item, required this.onDelete});

  final AdminAnnouncement item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final String status = item.isPublished
        ? 'Yayında · ${DateFormatter.long(item.publishedAt!)}'
        : 'Taslak · ${DateFormatter.long(item.updatedAt)}';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 0,
      color: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        onTap: () => context.go('/duyurular/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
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
                        Text(item.category.label, style: textTheme.bodySmall),
                        Text(
                          status,
                          style: textTheme.bodySmall?.copyWith(
                            color: item.isPublished
                                ? palette.success
                                : palette.warning,
                          ),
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
        ),
      ),
    );
  }
}
