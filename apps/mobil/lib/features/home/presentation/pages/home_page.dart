import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../neighborhood/presentation/my_neighborhood_card.dart';
import '../../../neighborhood/presentation/my_neighborhood_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../providers/home_provider.dart';
import '../widgets/announcements_section.dart';
import '../widgets/contact_strip.dart';
import '../widgets/e_services_section.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/statistics_section.dart';

/// Uygulamanın ana sayfası.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const Widget _gap = SizedBox(height: AppSpacing.xl);

  /// Arka plan görselinin opaklığı; yazıların okunabilmesi için düşüktür.
  static const double backgroundOpacityLight = 0.12;
  static const double backgroundOpacityDark = 0.08;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(),
            Expanded(
              child: DecoratedBox(
                key: const ValueKey<String>('home-background'),
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage(AppAssets.homeBackground),
                    fit: BoxFit.cover,
                    // Saray görselin alt yarısında; kesilmesin diye alta yaslı.
                    alignment: Alignment.bottomCenter,
                    opacity:
                        isDark ? backgroundOpacityDark : backgroundOpacityLight,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                child: RefreshIndicator(
                  onRefresh: () => Future.wait([
                    context.read<HomeProvider>().load(),
                    context.read<NotificationsProvider>().load(),
                    context.read<MyNeighborhoodProvider>().load(),
                  ]),
                  child: ListView(
                    key: const PageStorageKey<String>('home-list'),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
                    ),
                    children: const [
                      HomeSearchBar(),
                      _gap,
                      HeroBanner(),
                      _gap,
                      MyNeighborhoodCard(),
                      _gap,
                      EServicesSection(),
                      _gap,
                      AnnouncementsSection(),
                      _gap,
                      ContactStrip(),
                      _gap,
                      StatisticsSection(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
