import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'pharmacy_repository.dart';

/// Nöbetlere seçilebilen eczanelerin kayıtları.
class PharmacyListPage extends StatefulWidget {
  const PharmacyListPage({super.key});

  @override
  State<PharmacyListPage> createState() => _PharmacyListPageState();
}

class _PharmacyListPageState extends State<PharmacyListPage> {
  late final PharmacyRepository _repository =
      context.read<PharmacyRepository>();

  List<AdminPharmacy>? _items;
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
      final List<AdminPharmacy> items = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(AdminPharmacy item) async {
    if (!await confirmDelete(context, 'Eczane', item.details.name)) return;
    String message = 'Eczane silindi.';
    try {
      await _repository.delete(item.id);
    } on ApiException catch (error) {
      message = error.message;
    }
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<AdminPharmacy> visible = [
      for (final District district in District.values)
        for (final AdminPharmacy item in _items ?? const [])
          if (item.details.district == district &&
              SearchText.normalize('${item.details.name} ${district.label}')
                  .contains(_query))
            item,
    ];

    return PanelScaffold(
      title: 'Eczane kayıtları',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newPharmacy),
        icon: const Icon(Icons.add),
        label: const Text('Yeni eczane'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Eczane veya ilçe ara…',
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
                    ? 'Henüz eczane yok. İlk kaydı ekleyin.'
                    : 'Aramanıza uygun kayıt bulunamadı.',
              )
            else
              for (final AdminPharmacy item in visible)
                PanelCard(
                  onTap: () => context.go(PanelRoutes.pharmacy(item.id)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.details.name,
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${item.details.district.label} · '
                              '${item.details.phone}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sil',
                        onPressed: () => _delete(item),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
