import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/list_status.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../../account/data/account_session.dart';
import '../../data/repositories/notification_repository.dart';
import '../providers/notifications_provider.dart';

/// Hangi konularda bildirim görüneceği.
class NotificationPreferencesPage extends StatelessWidget {
  const NotificationPreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final String? email = context.select<AccountSession, String?>(
      (account) => account.user?.email,
    );
    // Hesap değişince tercihler yeniden okunur.
    return _PreferencesView(key: ValueKey(email), isSignedIn: email != null);
  }
}

class _PreferencesView extends StatefulWidget {
  const _PreferencesView({super.key, required this.isSignedIn});

  final bool isSignedIn;

  @override
  State<_PreferencesView> createState() => _PreferencesViewState();
}

class _PreferencesViewState extends State<_PreferencesView> {
  late final NotificationRepository _repository =
      context.read<NotificationRepository>();

  /// Yüklenene kadar `null`.
  Set<NotificationCategory>? _muted;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final Set<NotificationCategory> muted = await _repository.fetchMuted();
      if (mounted) setState(() => _muted = muted);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _set(NotificationCategory category, bool isOn) async {
    final Set<NotificationCategory> previous = _muted!;
    final Set<NotificationCategory> next = {
      ...previous.where((item) => item != category),
      if (!isOn) category,
    };
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NotificationsProvider notifications =
        context.read<NotificationsProvider>();
    setState(() {
      _muted = next;
      _isSaving = true;
    });
    try {
      await _repository.saveMuted(next);
      notifications.load();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      if (mounted) setState(() => _muted = previous);
    }
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Set<NotificationCategory>? muted = _muted;

    return ModulePage(
      title: 'Bildirim Tercihleri',
      subtitle: 'Görmek istediğiniz konular',
      fallbackRoute: AppRoutes.profile,
      children: [
        if (muted == null)
          ListStatus(
            isLoading: _error == null,
            errorMessage: _error,
            emptyMessage: '',
            onRetry: _load,
          )
        else ...[
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final NotificationCategory category
                    in NotificationCategory.values)
                  _switch(category, muted),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            widget.isSignedIn
                ? 'Tercihleriniz hesabınızda saklanır.'
                : 'Tercihleriniz bu cihazda saklanır.',
            style: textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _switch(
    NotificationCategory category,
    Set<NotificationCategory> muted,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    // Talep bildirimleri hesaba gelir; misafirin açıp kapatacağı bir şey yoktur.
    final bool isAvailable =
        widget.isSignedIn || category != NotificationCategory.whiteDesk;

    return SwitchListTile(
      value: isAvailable && !muted.contains(category),
      onChanged:
          isAvailable && !_isSaving ? (value) => _set(category, value) : null,
      secondary: Icon(category.icon, color: context.palette.accent),
      title: Text(category.label, style: textTheme.titleMedium),
      subtitle: Text(
        switch (category) {
          NotificationCategory.whiteDesk => isAvailable
              ? 'Talebinizin durumu değişince veya yanıtlanınca'
              : 'Giriş yapınca kullanılabilir',
          NotificationCategory.news => 'Yeni haber yayımlanınca',
          NotificationCategory.announcements => 'Yeni duyuru yayımlanınca',
          NotificationCategory.tenders => 'Yeni ihale ilanı yayımlanınca',
        },
        style: textTheme.bodySmall,
      ),
    );
  }
}
