import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../auth/auth_session.dart';
import 'notification_repository.dart';

/// Otomatik oluşan ve elle gönderilen bildirimlerin geçmişi.
class NotificationListPage extends StatefulWidget {
  const NotificationListPage({super.key});

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  late final NotificationRepository _repository =
      context.read<NotificationRepository>();

  List<SentNotification>? _items;
  bool _hasMore = false;
  String? _error;
  NotificationCategory? _category;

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
    _repository.removeListener(_load);
    super.dispose();
  }

  Future<void> _load({bool isNextPage = false}) async {
    final int request = ++_lastRequest;
    final List<SentNotification> previous =
        isNextPage ? _items ?? const [] : const [];
    try {
      final SentNotificationPage page = await _repository.fetchPage(
        category: _category,
        before: previous.lastOrNull,
      );
      if (!mounted || request != _lastRequest) return;
      setState(() {
        _items = [...previous, ...page.items];
        _hasMore = page.hasMore;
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

  void _filter(NotificationCategory? category) {
    setState(() {
      _category = category;
      _items = null;
      _error = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final List<SentNotification>? items = _items;
    // Talep bildirimlerini API yalnızca talepleri yönetebilenlere döndürür.
    final bool canSeeRequests = context.select<AuthSession, bool>(
      (session) => session.user?.canManageRequests ?? false,
    );

    return PanelScaffold(
      title: 'Bildirimler',
      section: PanelRoutes.notifications,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(PanelRoutes.newNotification),
        icon: const Icon(Icons.send_outlined),
        label: const Text('Yeni bildirim'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          bottomPadding: 96,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _category == null,
                  onSelected: (_) => _filter(null),
                ),
                for (final NotificationCategory category
                    in NotificationCategory.values)
                  if (canSeeRequests ||
                      category != NotificationCategory.whiteDesk)
                    ChoiceChip(
                      key: ValueKey(category),
                      label: Text(category.label),
                      selected: _category == category,
                      onSelected: (_) => _filter(category),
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
                text: _category == null
                    ? 'Henüz bildirim yok. Yayımlanan haber, duyuru ve '
                        'ihaleler burada görünür.'
                    : 'Bu konuda bildirim yok.',
              )
            else ...[
              for (final SentNotification item in items) _NotificationRow(item),
              if (_hasMore)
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

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.item);

  final SentNotification item;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? sentBy = item.sentBy;

    return PanelCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.category.icon, color: context.palette.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(item.message),
                if (item.url != null)
                  Text(item.url!, style: textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    DateFormatter.dateTime(item.createdAt),
                    item.category.label,
                    if (item.isPersonal) 'Talep sahibine' else 'Herkese',
                    if (sentBy == null) 'Otomatik' else 'Gönderen: $sentBy',
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
