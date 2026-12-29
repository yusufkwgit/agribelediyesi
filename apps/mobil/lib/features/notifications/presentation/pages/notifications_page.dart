import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/icon_box.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/utils/external_launcher.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../../white_desk/presentation/providers/white_desk_provider.dart';
import '../providers/notifications_provider.dart';

/// Bildirimler ekranı.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    // Yükleme dinleyicileri çizim sırasında uyarmasın.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsProvider>().load();
    });
  }

  Future<void> _open(AppNotification item) async {
    context.read<NotificationsProvider>().markRead(item);
    switch (item) {
      case AppNotification(
          target: NotificationTarget.request,
          :final String trackingCode
        ):
        // Başka cihazdan gönderilen talep henüz yüklenmemiş olabilir.
        final WhiteDeskProvider whiteDesk = context.read<WhiteDeskProvider>();
        if (whiteDesk.findByCode(trackingCode) == null) {
          await whiteDesk.load();
          if (!mounted) return;
        }
        context.push(AppRoutes.whiteDeskRequest(trackingCode));
      case AppNotification(
          target: NotificationTarget.news,
          :final String targetId
        ):
        context.push(AppRoutes.newsDetail(targetId));
      case AppNotification(
          target: NotificationTarget.announcement,
          :final String targetId
        ):
        context.push(AppRoutes.announcementDetail(targetId));
      case AppNotification(
          target: NotificationTarget.tender,
          :final String targetId
        ):
        context.push(AppRoutes.tenderDetail(targetId));
      case AppNotification(target: NotificationTarget.link, :final Uri url):
        ExternalLauncher.open(
          context,
          url,
          errorMessage: 'Bağlantı açılamadı.',
        );
    }
  }

  Future<void> _markAllRead() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<NotificationsProvider>().markAllRead();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final NotificationsProvider provider =
        context.watch<NotificationsProvider>();
    final List<AppNotification> items = provider.items;
    final int unread = provider.unreadCount;

    return ModulePage(
      title: 'Bildirimler',
      subtitle: unread > 0 ? '$unread okunmamış' : 'Hepsi okundu',
      fallbackRoute: AppRoutes.home,
      onRefresh: provider.load,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.notificationPreferences),
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Tercihler'),
            ),
            TextButton.icon(
              onPressed: unread > 0 ? _markAllRead : null,
              icon: const Icon(Icons.done_all, size: 18),
              label: const Text('Tümünü okundu yap'),
            ),
          ],
        ),
        // Yenileme başarısız olsa da eldeki bildirimler görünür kalır.
        if (items.isEmpty)
          ListStatus(
            isLoading: provider.isLoading,
            errorMessage: provider.errorMessage,
            emptyMessage: 'Son 30 günde bildirim yok.',
            onRetry: provider.load,
          )
        else
          for (final AppNotification item in items) ...[
            const SizedBox(height: AppSpacing.sm),
            _NotificationTile(item: item, onTap: () => _open(item)),
          ],
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      color: item.isRead ? null : palette.accentContainer,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: item.category.icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: item.isRead
                      ? textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w400)
                      : textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs / 2),
                Text(
                  item.message,
                  style: textTheme.bodyMedium,
                  // Bağlantısı olmayan mesajın tamamı yalnızca burada okunur.
                  maxLines: item.target == null ? null : 3,
                  overflow: item.target == null ? null : TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${item.category.label} · '
                  '${DateFormatter.dateTime(item.createdAt)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (!item.isRead) ...[
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.circle,
              size: 10,
              color: palette.accent,
              semanticLabel: 'Okunmadı',
            ),
          ],
        ],
      ),
    );
  }
}
