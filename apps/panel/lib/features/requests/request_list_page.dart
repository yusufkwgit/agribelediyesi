import 'dart:async';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import 'request_repository.dart';

/// Vatandaş talepleri; filtre ve arama sunucuda yapılır.
class RequestListPage extends StatefulWidget {
  const RequestListPage({super.key, this.initialFilter});

  /// Bir [RequestStatus] adı veya [PanelRoutes.overdueFilter]; tanınmayan
  /// değer yok sayılır.
  final String? initialFilter;

  @override
  State<RequestListPage> createState() => _RequestListPageState();
}

class _RequestListPageState extends State<RequestListPage> {
  static const Duration _searchDelay = Duration(milliseconds: 400);

  late final RequestRepository _repository = context.read<RequestRepository>();

  List<RequestSummary>? _items;
  int _total = 0;
  String? _error;
  late RequestStatus? _status =
      RequestStatus.values.asNameMap()[widget.initialFilter];
  late bool _isOverdue = widget.initialFilter == PanelRoutes.overdueFilter;
  String _search = '';
  Timer? _searchTimer;

  /// Geç gelen eski yanıtın yeni filtrenin sonucunu ezmesini önler.
  int _lastRequest = 0;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _repository.removeListener(_load);
    super.dispose();
  }

  Future<void> _load({bool isNextPage = false}) async {
    final int request = ++_lastRequest;
    final List<RequestSummary> previous =
        isNextPage ? _items ?? const [] : const [];
    try {
      final RequestPage page = await _repository.fetchPage(
        status: _status,
        isOverdue: _isOverdue,
        search: _search,
        skip: previous.length,
      );
      if (!mounted || request != _lastRequest) return;
      setState(() {
        _items = [...previous, ...page.items];
        _total = page.total;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted || request != _lastRequest) return;
      if (isNextPage) {
        showMessage(context, error.message);
      } else {
        setState(() => _error = error.message);
      }
    }
  }

  void _filter({RequestStatus? status, bool isOverdue = false}) {
    setState(() {
      _status = status;
      _isOverdue = isOverdue;
      _items = null;
    });
    _load();
  }

  void _searchLater(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      setState(() {
        _search = value.trim();
        _items = null;
      });
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<RequestSummary>? items = _items;

    return PanelScaffold(
      title: 'Beyaz Masa',
      section: PanelRoutes.requests,
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Takip kodu, isim, telefon veya metin ara…',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _searchLater,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  tooltip: 'Yenile',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final RequestStatus? status in [
                  null,
                  ...RequestStatus.values,
                ])
                  ChoiceChip(
                    label: Text(status?.label ?? 'Tümü'),
                    selected: !_isOverdue && status == _status,
                    onSelected: (_) => _filter(status: status),
                  ),
                ChoiceChip(
                  label: const Text('Geciken'),
                  selected: _isOverdue,
                  onSelected: (_) => _filter(isOverdue: true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (items == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              StatusMessage(
                text: _status == null && !_isOverdue && _search.isEmpty
                    ? 'Henüz talep yok.'
                    : 'Aramanıza uygun talep bulunamadı.',
              )
            else ...[
              Text(
                '$_total talep',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final RequestSummary item in items) _RequestRow(item: item),
              if (items.length < _total)
                Center(
                  child: OutlinedButton(
                    onPressed: () => _load(isNextPage: true),
                    child: const Text('Daha fazla göster'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.item});

  final RequestSummary item;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final Color color = switch (item.status) {
      RequestStatus.alindi => palette.warning,
      RequestStatus.inceleniyor => palette.accent,
      RequestStatus.cozuldu => palette.success,
      RequestStatus.reddedildi => palette.textSecondary,
    };

    return PanelCard(
      onTap: () => context.go(PanelRoutes.request(item.id)),
      child: Row(
        children: [
          Icon(item.category.icon, color: palette.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.category.label} · ${item.neighborhood}',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      item.status.label,
                      style: textTheme.bodySmall?.copyWith(color: color),
                    ),
                    Text(
                      '${item.trackingCode} · '
                      '${DateFormatter.dateTime(item.createdAt)}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          for (final (bool isShown, IconData icon, String label) in [
            (item.hasPhoto, Icons.photo_outlined, 'Fotoğraflı'),
            (item.hasVideo, Icons.videocam_outlined, 'Videolu'),
          ])
            if (isShown)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: Icon(icon, size: 20, semanticLabel: label),
              ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
