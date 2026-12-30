import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../audit_logs/audit_log_repository.dart';
import '../content/content_type.dart';
import 'dashboard_repository.dart';
import 'request_charts.dart';

/// Panelin ana sayfası: bekleyen işler ve genel durum.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Dashboard? _dashboard;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final Dashboard dashboard =
          await context.read<DashboardRepository>().fetch();
      if (!mounted) return;
      setState(() {
        _dashboard = dashboard;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Dashboard? dashboard = _dashboard;
    final DateTime today = TurkeyTime.now();

    return PanelScaffold(
      title: 'Ana Sayfa',
      section: PanelRoutes.home,
      body: RefreshIndicator(
        onRefresh: _load,
        child: PanelList(
          maxWidth: 1200,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${DateFormatter.long(today)}, '
                    '${DateFormatter.weekday(today)}',
                  ),
                ),
                IconButton(
                  tooltip: 'Yenile',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_error != null)
              StatusMessage(text: _error!, onRetry: _load)
            else if (dashboard == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) =>
                    _DashboardBody(dashboard, width: constraints.maxWidth),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody(this.dashboard, {required this.width});

  final Dashboard dashboard;
  final double width;

  @override
  Widget build(BuildContext context) {
    final RequestDashboard? requests = dashboard.requests;
    final List<AuditLog>? logs = dashboard.recentLogs;

    final Widget attention = _Section(
      title: 'Dikkat gerekenler',
      child: _Attention(dashboard),
    );
    final Widget? quickAdd = dashboard.content == null
        ? null
        : const _Section(title: 'Hızlı ekle', child: _QuickAdd());
    final Widget? daily = requests == null
        ? null
        : _Section(
            title: 'Son 30 günde gelen talepler: ${requests.recentTotal}',
            child: requests.recentTotal == 0
                ? const Text('Bu dönemde talep gelmedi.')
                : DailyRequestChart(days: requests.daily),
          );
    final Widget? categories = requests == null || requests.categories.isEmpty
        ? null
        : _Section(
            title: 'Konulara göre, son 30 gün',
            child: RequestCategoryChart(categories: requests.categories),
          );
    final Widget? recentLogs = logs == null
        ? null
        : _Section(
            title: 'Son işlemler',
            action: TextButton(
              onPressed: () => context.go(PanelRoutes.auditLogs),
              child: const Text('Tümünü gör'),
            ),
            child: _RecentLogs(logs),
          );

    final List<Widget> left = [attention, if (daily != null) daily];
    final List<Widget> right = [
      if (quickAdd != null) quickAdd,
      if (categories != null) categories,
      if (recentLogs != null) recentLogs,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatCards(dashboard, width: width),
        const SizedBox(height: AppSpacing.sm),
        if (width >= 800 && right.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: Column(children: left)),
              const SizedBox(width: AppSpacing.lg),
              Expanded(flex: 2, child: Column(children: right)),
            ],
          )
        else ...[
          attention,
          if (quickAdd != null) quickAdd,
          if (daily != null) daily,
          if (categories != null) categories,
          if (recentLogs != null) recentLogs,
        ],
      ],
    );
  }
}

class _StatCards extends StatelessWidget {
  const _StatCards(this.dashboard, {required this.width});

  final Dashboard dashboard;
  final double width;

  @override
  Widget build(BuildContext context) {
    final ContentDashboard? content = dashboard.content;
    final RequestDashboard? requests = dashboard.requests;
    final List<_StatCard> cards = [
      if (requests != null) ...[
        _StatCard(
          icon: Icons.mark_email_unread_outlined,
          label: 'Yeni talep',
          value: '${requests.newCount}',
          route: PanelRoutes.requestsWith(RequestStatus.alindi.name),
        ),
        _StatCard(
          icon: Icons.manage_search,
          label: 'İncelenen talep',
          value: '${requests.inProgress}',
          route: PanelRoutes.requestsWith(RequestStatus.inceleniyor.name),
        ),
        _StatCard(
          icon: Icons.star_outline,
          label: switch (requests.satisfaction) {
            null => 'Henüz puan yok',
            final value => 'Memnuniyet (${value.count} puan)',
          },
          value: switch (requests.satisfaction) {
            null => '–',
            final value =>
              '${value.average.toStringAsFixed(1).replaceFirst('.', ',')} / 5',
          },
          route: PanelRoutes.requestsWith(RequestStatus.cozuldu.name),
        ),
      ],
      if (content != null) ...[
        _StatCard(
          icon: Icons.edit_note,
          label: 'Yayın bekleyen taslak',
          value: '${content.draftTotal}',
          // En çok taslağı olan bölümü açar.
          route: content.drafts.isEmpty
              ? null
              : _draftsRoute(
                  content.drafts
                      .reduce((a, b) => b.count > a.count ? b : a)
                      .module,
                ),
        ),
        _StatCard(
          icon: Icons.event_outlined,
          label: 'Yaklaşan etkinlik',
          value: '${content.upcomingEvents}',
          route: ContentType.events.route,
        ),
      ],
    ];
    final int columns = switch (width) {
      >= 900 => cards.length,
      >= 480 => 2,
      _ => 1,
    };
    final double cardWidth =
        ((width - AppSpacing.md * (columns - 1)) / columns).floorToDouble();

    return Wrap(
      spacing: AppSpacing.md,
      children: [
        for (final _StatCard card in cards)
          SizedBox(width: cardWidth, child: card),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? route;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final String? route = this.route;

    return PanelCard(
      onTap: route == null ? null : () => context.go(route),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.accentContainer,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(icon, color: palette.accent),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Başlıklı kart.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: PanelCard(
          child: Padding(
            // Kartın sağ iç boşluğu soldakinden dardır.
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (action != null) action!,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                child,
              ],
            ),
          ),
        ),
      );
}

class _Attention extends StatelessWidget {
  const _Attention(this.dashboard);

  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final RequestDashboard? requests = dashboard.requests;
    final ContentDashboard? content = dashboard.content;
    final String today = DateFormatter.isoDate(TurkeyTime.now());

    final List<Widget> rows = [
      if (requests != null && requests.overdue > 0)
        _AttentionRow(
          icon: Icons.schedule,
          color: palette.error,
          text: '${requests.overdue} talep ${requests.overdueDays} günden '
              'uzun süredir bekliyor',
          route: PanelRoutes.requestsWith(PanelRoutes.overdueFilter),
        ),
      if (content != null) ...[
        for (final DateTime date in content.missingDuties)
          _AttentionRow(
            icon: Icons.local_pharmacy_outlined,
            color: palette.warning,
            text: '${DateFormatter.isoDate(date) == today ? 'Bugün' : 'Yarın'} '
                'için nöbetçi eczane girilmemiş',
            route: PanelRoutes.duty(date),
            isForm: true,
          ),
        for (final DraftCount draft in content.drafts)
          _AttentionRow(
            icon: Icons.edit_note,
            color: palette.accent,
            text: '${draft.count} ${draft.module.singularLower} '
                'taslakta bekliyor',
            route: _draftsRoute(draft.module),
          ),
      ],
    ];

    return rows.isEmpty
        ? Row(
            children: [
              Icon(Icons.check_circle_outline, color: palette.success),
              const SizedBox(width: AppSpacing.md),
              const Text('Bekleyen iş yok'),
            ],
          )
        : Column(children: rows);
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({
    required this.icon,
    required this.color,
    required this.text,
    required this.route,
    this.isForm = false,
  });

  final IconData icon;
  final Color color;
  final String text;
  final String route;

  /// Formdan geri dönülünce listeye değil ana sayfaya gelinir.
  final bool isForm;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => isForm ? context.push(route) : context.go(route),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(text)),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      );
}

class _QuickAdd extends StatelessWidget {
  const _QuickAdd();

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final ContentType type in [
            ContentType.announcements,
            ContentType.news,
          ])
            OutlinedButton.icon(
              // Geri düğmesi buraya döner.
              onPressed: () => context.push(PanelRoutes.newItem(type)),
              icon: Icon(type.icon),
              label: Text('Yeni ${type.singularLower}'),
            ),
          OutlinedButton.icon(
            onPressed: () => context.go(PanelRoutes.duties),
            icon: const Icon(Icons.local_pharmacy_outlined),
            label: const Text('Nöbet gir'),
          ),
        ],
      );
}

class _RecentLogs extends StatelessWidget {
  const _RecentLogs(this.logs);

  final List<AuditLog> logs;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const Text('Henüz işlem yok.');
    final TextStyle? small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final AuditLog log in logs)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${log.userName} · ${DateFormatter.dateTime(log.createdAt)}',
                  style: small,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Modülün listesi; destekleyen bölümlerde yalnızca taslaklar.
String _draftsRoute(AuditModule module) => switch (module) {
      AuditModule.announcements =>
        PanelRoutes.drafts(ContentType.announcements),
      AuditModule.news => PanelRoutes.drafts(ContentType.news),
      AuditModule.events => PanelRoutes.drafts(ContentType.events),
      AuditModule.tenders => PanelRoutes.drafts(ContentType.tenders),
      AuditModule.obituaries => PanelRoutes.obituaries,
      AuditModule.applicationGuides => PanelRoutes.applicationGuides,
      _ => PanelRoutes.home,
    };
