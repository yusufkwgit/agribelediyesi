import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'obituary_repository.dart';

class ObituaryListPage extends StatefulWidget {
  const ObituaryListPage({super.key});

  @override
  State<ObituaryListPage> createState() => _ObituaryListPageState();
}

class _ObituaryListPageState extends State<ObituaryListPage> {
  late final ObituaryRepository _repository =
      context.read<ObituaryRepository>();

  List<AdminObituary>? _items;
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
      final List<AdminObituary> items = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(AdminObituary item) async {
    if (!await confirmDelete(context, 'Vefat ilanı', item.details.fullName)) {
      return;
    }
    String message = 'Vefat ilanı silindi.';
    try {
      await _repository.delete(item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final List<AdminObituary> visible = [
      for (final AdminObituary item in _items ?? const [])
        if (SearchText.normalize(
          '${item.details.fullName} ${item.details.neighborhood}',
        ).contains(_query))
          item,
    ];

    return PanelScaffold(
      title: 'Vefat İlanları',
      section: PanelRoutes.obituaries,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newObituary),
        icon: const Icon(Icons.add),
        label: const Text('Yeni vefat ilanı'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'İsim veya mahalle ara…',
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
                    ? 'Henüz vefat ilanı yok. İlk kaydı ekleyin.'
                    : 'Aramanıza uygun kayıt bulunamadı.',
              )
            else
              for (final AdminObituary item in visible)
                _ObituaryRow(item: item, onDelete: () => _delete(item)),
          ],
        ),
      ),
    );
  }
}

class _ObituaryRow extends StatelessWidget {
  const _ObituaryRow({required this.item, required this.onDelete});

  final AdminObituary item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final Obituary details = item.details;
    final (String label, Color color) = switch (item) {
      AdminObituary(isPublished: false) => ('Taslak', palette.warning),
      AdminObituary(isPast: true) => ('Süresi doldu', palette.textSecondary),
      _ => ('Yayında', palette.success),
    };

    return PanelCard(
      onTap: () => context.go(PanelRoutes.obituary(item.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(details.nameWithAge, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      [
                        DateFormatter.long(details.funeralDate),
                        if (details.status case final FuneralStatus status)
                          status.label,
                      ].join(' · '),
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
