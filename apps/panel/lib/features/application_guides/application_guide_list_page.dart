import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'application_guide_repository.dart';

/// Yayındaki ve taslak başvuru rehberleri.
class ApplicationGuideListPage extends StatefulWidget {
  const ApplicationGuideListPage({super.key});

  @override
  State<ApplicationGuideListPage> createState() =>
      _ApplicationGuideListPageState();
}

class _ApplicationGuideListPageState extends State<ApplicationGuideListPage> {
  late final ApplicationGuideRepository _repository =
      context.read<ApplicationGuideRepository>();

  List<AdminApplicationGuide>? _items;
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
      final List<AdminApplicationGuide> items = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(ApplicationGuide guide) async {
    if (!await confirmDelete(context, 'Rehber', guide.title)) return;
    String message = 'Rehber silindi.';
    try {
      await _repository.delete(guide.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Başvuru Rehberi',
      section: PanelRoutes.applicationGuides,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newApplicationGuide),
        icon: const Icon(Icons.add),
        label: const Text('Yeni rehber'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (_items == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_items!.isEmpty)
              const StatusMessage(
                text: 'Henüz rehber yok. İlk rehberi ekleyin.',
              )
            else
              for (final AdminApplicationGuide item in _items!)
                _GuideRow(item: item, onDelete: () => _delete(item.details)),
          ],
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.item, required this.onDelete});

  final AdminApplicationGuide item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final ApplicationGuide guide = item.details;

    return PanelCard(
      onTap: () => context.go(PanelRoutes.applicationGuide(guide.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(guide.title, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      item.isPublished ? 'Yayında' : 'Taslak',
                      style: textTheme.bodySmall?.copyWith(
                        color: item.isPublished
                            ? palette.success
                            : palette.warning,
                      ),
                    ),
                    Text(
                      '${guide.sections.length} başlık · '
                      'Güncelleme: ${DateFormatter.long(guide.updatedAt)}',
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
