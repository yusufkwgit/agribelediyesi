import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/placeholder_page.dart';
import '../../features/account/presentation/pages/change_password_page.dart';
import '../../features/account/presentation/pages/delete_account_page.dart';
import '../../features/account/presentation/pages/forgot_password_page.dart';
import '../../features/account/presentation/pages/login_page.dart';
import '../../features/account/presentation/pages/privacy_notice_page.dart';
import '../../features/account/presentation/pages/register_page.dart';
import '../../features/announcements/presentation/pages/announcement_detail_page.dart';
import '../../features/announcements/presentation/pages/announcements_page.dart';
import '../../features/application_guides/presentation/pages/application_guide_detail_page.dart';
import '../../features/application_guides/presentation/pages/application_guides_page.dart';
import '../../features/city_guide/presentation/pages/city_info_detail_page.dart';
import '../../features/city_guide/presentation/pages/city_photos_page.dart';
import '../../features/city_guide/presentation/pages/city_places_page.dart';
import '../../features/contacts/presentation/pages/contacts_page.dart';
import '../../features/e_municipality/presentation/pages/e_municipality_page.dart';
import '../../features/events/presentation/pages/event_detail_page.dart';
import '../../features/events/presentation/pages/events_page.dart';
import '../../features/home/data/home_content.dart';
import '../../features/home/data/models/home_shortcut.dart';
import '../../features/home/presentation/pages/city_guide_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/mayor/presentation/pages/mayor_page.dart';
import '../../features/neighborhood/presentation/my_neighborhood_page.dart';
import '../../features/news/presentation/pages/news_detail_page.dart';
import '../../features/news/presentation/pages/news_page.dart';
import '../../features/notifications/presentation/pages/notification_preferences_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/obituaries/presentation/pages/obituaries_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/pharmacies/presentation/pages/pharmacies_page.dart';
import '../../features/search/presentation/pages/search_page.dart';
import '../../features/tenders/presentation/pages/tender_detail_page.dart';
import '../../features/tenders/presentation/pages/tenders_page.dart';
import '../../features/transport/presentation/pages/bus_line_detail_page.dart';
import '../../features/transport/presentation/pages/qr_page.dart';
import '../../features/transport/presentation/pages/transport_page.dart';
import '../../features/white_desk/presentation/pages/new_request_page.dart';
import '../../features/white_desk/presentation/pages/request_detail_page.dart';
import '../../features/white_desk/presentation/pages/white_desk_page.dart';
import '../shell/main_shell.dart';
import 'app_routes.dart';

/// go_router yapılandırması.
///
/// Alt menü sekmeleri ve tüm modüller [StatefulShellRoute] içindedir. `push`
/// ile açılan modül, o an açık olan sekmenin üzerinde gösterilir. Hizmet
/// sayfaları kök navigator üzerinde (alt menüsüz) açılır.
abstract final class AppRouter {
  static GoRouter create({String initialLocation = AppRoutes.home}) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (context, state) => const HomePage(),
                ),
                GoRoute(
                  path: AppRoutes.notifications,
                  builder: (context, state) => const NotificationsPage(),
                ),
                // Alt menü görünür kalır; sonuçtan geri dönünce arama korunur.
                GoRoute(
                  path: AppRoutes.search,
                  builder: (context, state) => SearchPage(
                    initialQuery: state.uri.queryParameters['q'] ?? '',
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.whiteDesk,
                  builder: (context, state) => const WhiteDeskPage(),
                  routes: [
                    GoRoute(
                      path: 'yeni',
                      builder: (context, state) => const NewRequestPage(),
                    ),
                    GoRoute(
                      path: 'talep/:kod',
                      builder: (context, state) => RequestDetailPage(
                        trackingCode: state.pathParameters['kod']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.qr,
                  builder: (context, state) => const QrPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.city,
                  builder: (context, state) => const CityGuidePage(),
                ),
                // Tasarımda bu modüllerde alt menü görünür kalır.
                GoRoute(
                  path: AppRoutes.myNeighborhood,
                  builder: (context, state) => const MyNeighborhoodPage(),
                ),
                GoRoute(
                  path: AppRoutes.news,
                  builder: (context, state) => const NewsPage(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => NewsDetailPage(
                        articleId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.announcements,
                  builder: (context, state) => const AnnouncementsPage(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => AnnouncementDetailPage(
                        announcementId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.events,
                  builder: (context, state) => const EventsPage(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => EventDetailPage(
                        eventId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.obituaries,
                  builder: (context, state) => const ObituariesPage(),
                ),
                GoRoute(
                  path: AppRoutes.transport,
                  builder: (context, state) => const TransportPage(),
                  routes: [
                    GoRoute(
                      path: 'hat/:id',
                      builder: (context, state) => BusLineDetailPage(
                        lineId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.mayor,
                  builder: (context, state) => const MayorPage(),
                ),
                GoRoute(
                  path: AppRoutes.tenders,
                  builder: (context, state) => const TendersPage(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => TenderDetailPage(
                        tenderId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.applicationGuides,
                  builder: (context, state) => const ApplicationGuidesPage(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) => ApplicationGuideDetailPage(
                        guideId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.eMunicipality,
                  builder: (context, state) => const EMunicipalityPage(),
                ),
                GoRoute(
                  path: AppRoutes.pharmacies,
                  builder: (context, state) => const PharmaciesPage(),
                ),
                GoRoute(
                  path: '${AppRoutes.cityInfo}/:topic',
                  builder: (context, state) => CityInfoDetailPage(
                    topicId: state.pathParameters['topic']!,
                  ),
                ),
                GoRoute(
                  path: AppRoutes.cityPlaces,
                  builder: (context, state) => const CityPlacesPage(),
                ),
                GoRoute(
                  path: AppRoutes.cityPhotos,
                  builder: (context, state) => const CityPhotosPage(),
                ),
                GoRoute(
                  path: AppRoutes.contacts,
                  builder: (context, state) => const ContactsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (context, state) => const ProfilePage(),
                ),
                GoRoute(
                  path: AppRoutes.login,
                  builder: (context, state) => const LoginPage(),
                ),
                GoRoute(
                  path: AppRoutes.register,
                  builder: (context, state) => const RegisterPage(),
                ),
                GoRoute(
                  path: AppRoutes.forgotPassword,
                  builder: (context, state) => const ForgotPasswordPage(),
                ),
                GoRoute(
                  path: AppRoutes.changePassword,
                  builder: (context, state) => const ChangePasswordPage(),
                ),
                GoRoute(
                  path: AppRoutes.deleteAccount,
                  builder: (context, state) => const DeleteAccountPage(),
                ),
                GoRoute(
                  path: AppRoutes.privacyNotice,
                  builder: (context, state) => const PrivacyNoticePage(),
                ),
                GoRoute(
                  path: AppRoutes.notificationPreferences,
                  builder: (context, state) =>
                      const NotificationPreferencesPage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '${AppRoutes.services}/:slug',
          builder: (context, state) {
            final HomeShortcut? service =
                HomeContent.findService(state.pathParameters['slug']!);
            return PlaceholderPage(
              title: service?.title ?? 'Hizmet',
              icon: service?.icon ?? Icons.miscellaneous_services_outlined,
            );
          },
        ),
      ],
      errorBuilder: (context, state) => const PlaceholderPage(
        title: 'Sayfa Bulunamadı',
        icon: Icons.error_outline,
        description: 'Aradığınız sayfa bulunamadı.',
      ),
    );
  }
}
