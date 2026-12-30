import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/icon_box.dart';
import 'my_neighborhood_provider.dart';
import 'status_style.dart';

/// Ana sayfada yalnızca seçilen mahallenin durumunu gösteren kart.
class MyNeighborhoodCard extends StatefulWidget {
  const MyNeighborhoodCard({super.key});

  @override
  State<MyNeighborhoodCard> createState() => _MyNeighborhoodCardState();
}

class _MyNeighborhoodCardState extends State<MyNeighborhoodCard> {
  // Uygulama saatler sonra öne gelince eski yol bilgisi kalmasın.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: context.read<MyNeighborhoodProvider>().load,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MyNeighborhoodProvider provider =
        context.watch<MyNeighborhoodProvider>();
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? selected = provider.selected;

    return AppCard(
      onTap: () => context.push(AppRoutes.myNeighborhood),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBox(icon: Icons.holiday_village_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected ?? context.tr('Mahallem'),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (selected == null)
                  Text(
                    context.tr(
                      'Mahallenizi seçin; yol durumu, su kesintisi ve kış '
                      'uyarılarını burada görün.',
                    ),
                    style: textTheme.bodySmall,
                  )
                else
                  ..._status(context, provider),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: palette.textSecondary),
        ],
      ),
    );
  }

  List<Widget> _status(BuildContext context, MyNeighborhoodProvider provider) {
    final AppPalette palette = context.palette;
    final TextStyle? style = Theme.of(context).textTheme.bodySmall;
    final RoadStatus? road = provider.road;
    final List<NeighborhoodNotice> notices = provider.notices;

    if (provider.errorMessage case final String error) {
      return [Text(context.tr(error), style: style)];
    }
    if (provider.data == null) {
      return [Text(context.tr('Yükleniyor…'), style: style)];
    }
    if (road == null && notices.isEmpty) {
      return [
        Text(context.tr('Girilmiş kesinti veya uyarı yok.'), style: style),
      ];
    }
    return [
      if (road != null)
        _StatusLine(
          icon: roadIcon(road.state!),
          color: roadColor(road.state!, palette),
          text: context.tr(road.state!.label),
          detail: context.tr(
            'Son güncelleme: {zaman}',
            {'zaman': context.language.dateTime(road.updatedAt)},
          ),
        ),
      for (final NeighborhoodNotice notice in notices)
        _StatusLine(
          icon: noticeIcon(notice.kind),
          color: palette.accent,
          text: context.tr(notice.kind?.label ?? 'Bilgi'),
          detail: noticeTiming(notice, context.language),
        ),
    ];
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.color,
    required this.text,
    required this.detail,
  });

  final IconData icon;
  final Color color;
  final String text;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(detail, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
