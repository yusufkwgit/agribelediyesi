import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/application_guides/application_guide_form_page.dart';
import '../features/application_guides/application_guide_list_page.dart';
import '../features/application_guides/application_guide_repository.dart';
import '../features/audit_logs/audit_log_page.dart';
import '../features/audit_logs/audit_log_repository.dart';
import '../features/auth/auth_session.dart';
import '../features/auth/change_password_page.dart';
import '../features/auth/login_page.dart';
import '../features/auth/panel_user.dart';
import '../features/bus_routes/bus_route_form_page.dart';
import '../features/bus_routes/bus_route_list_page.dart';
import '../features/bus_routes/bus_route_repository.dart';
import '../features/content/content_form_page.dart';
import '../features/content/content_list_page.dart';
import '../features/content/content_repository.dart';
import '../features/content/content_type.dart';
import '../features/content/image_field.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/dashboard/dashboard_repository.dart';
import '../features/notifications/notification_form_page.dart';
import '../features/notifications/notification_list_page.dart';
import '../features/notifications/notification_repository.dart';
import '../features/neighborhoods/neighborhood_page.dart';
import '../features/neighborhoods/neighborhood_repository.dart';
import '../features/neighborhoods/notice_form_page.dart';
import '../features/obituaries/obituary_form_page.dart';
import '../features/obituaries/obituary_list_page.dart';
import '../features/obituaries/obituary_repository.dart';
import '../features/pharmacies/duty_form_page.dart';
import '../features/pharmacies/duty_import_page.dart';
import '../features/pharmacies/duty_list_page.dart';
import '../features/pharmacies/pharmacy_form_page.dart';
import '../features/pharmacies/pharmacy_list_page.dart';
import '../features/pharmacies/pharmacy_repository.dart';
import '../features/requests/request_detail_page.dart';
import '../features/requests/request_list_page.dart';
import '../features/requests/request_repository.dart';
import '../features/users/user_form_page.dart';
import '../features/users/user_list_page.dart';
import '../features/users/user_repository.dart';
import 'panel_scaffold.dart';
import 'panel_theme.dart';
import 'routes.dart';
import 'theme_mode_controller.dart';

/// Panelin kök widget'ı. Oturum durumu hangi ekranın açılacağını belirler.
class PanelApp extends StatefulWidget {
  const PanelApp({
    super.key,
    required this.session,
    required this.themeMode,
    this.pickImage = pickImageFromDevice,
    this.pickSheet = pickSheetFromDevice,
  });

  final AuthSession session;
  final ThemeModeController themeMode;
  final ImagePick pickImage;
  final SheetPick pickSheet;

  @override
  State<PanelApp> createState() => _PanelAppState();
}

class _PanelAppState extends State<PanelApp> {
  late final GoRouter _router = GoRouter(
    routes: [
      // Yetkisiz oturumu [_AuthGate] buraya gelmeden durdurur.
      GoRoute(
        path: PanelRoutes.home,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const DashboardPage(),
        ),
      ),
      for (final ContentType type in ContentType.values)
        GoRoute(
          path: type.route,
          pageBuilder: (_, state) => NoTransitionPage(
            key: state.pageKey,
            child: _Restricted(
                canAccess: _canManageContent,
                child: ContentListPage(
                  type: type,
                  onlyDrafts:
                      state.uri.queryParameters[PanelRoutes.filterParam] ==
                          PanelRoutes.draftFilter,
                )),
          ),
          routes: [
            GoRoute(
              path: 'yeni',
              builder: (_, __) => _Restricted(
                  canAccess: _canManageContent,
                  child: ContentFormPage(type: type)),
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => _Restricted(
                  canAccess: _canManageContent,
                  child: ContentFormPage(
                    key: ValueKey(state.pathParameters['id']),
                    type: type,
                    itemId: state.pathParameters['id'],
                  )),
            ),
          ],
        ),
      GoRoute(
        path: PanelRoutes.obituaries,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: ObituaryListPage()),
        ),
        routes: [
          GoRoute(
              path: 'yeni',
              builder: (_, __) => const _Restricted(
                  canAccess: _canManageContent, child: ObituaryFormPage())),
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
                canAccess: _canManageContent,
                child: ObituaryFormPage(
                  key: ValueKey(state.pathParameters['id']),
                  itemId: state.pathParameters['id'],
                )),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.neighborhoods,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: NeighborhoodPage()),
        ),
        routes: [
          GoRoute(
              path: 'yeni',
              builder: (_, __) => const _Restricted(
                  canAccess: _canManageContent, child: NoticeFormPage())),
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
                canAccess: _canManageContent,
                child: NoticeFormPage(
                  key: ValueKey(state.pathParameters['id']),
                  itemId: state.pathParameters['id'],
                )),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.duties,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: DutyListPage()),
        ),
        routes: [
          GoRoute(
            path: 'gun/:date',
            builder: (_, state) => _Restricted(
                canAccess: _canManageContent,
                child: DutyFormPage(
                  key: ValueKey(state.pathParameters['date']),
                  date: DateTime.tryParse(state.pathParameters['date']!),
                )),
          ),
          GoRoute(
            path: 'yukle',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageContent, child: DutyImportPage()),
          ),
          GoRoute(
            path: 'eczaneler',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageContent, child: PharmacyListPage()),
            routes: [
              GoRoute(
                path: 'yeni',
                builder: (_, __) => const _Restricted(
                    canAccess: _canManageContent, child: PharmacyFormPage()),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) => _Restricted(
                    canAccess: _canManageContent,
                    child: PharmacyFormPage(
                      key: ValueKey(state.pathParameters['id']),
                      itemId: state.pathParameters['id'],
                    )),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.busRoutes,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: BusRouteListPage()),
        ),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageContent, child: BusRouteFormPage()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
              canAccess: _canManageContent,
              child: BusRouteFormPage(
                key: ValueKey(state.pathParameters['id']),
                itemId: state.pathParameters['id'],
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.applicationGuides,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: ApplicationGuideListPage()),
        ),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageContent,
                child: ApplicationGuideFormPage()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
              canAccess: _canManageContent,
              child: ApplicationGuideFormPage(
                key: ValueKey(state.pathParameters['id']),
                itemId: state.pathParameters['id'],
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.notifications,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageContent, child: NotificationListPage()),
        ),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageContent, child: NotificationFormPage()),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.requests,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: _Restricted(
              canAccess: _canManageRequests,
              child: RequestListPage(
                initialFilter:
                    state.uri.queryParameters[PanelRoutes.filterParam],
              )),
        ),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
              canAccess: _canManageRequests,
              child: RequestDetailPage(
                key: ValueKey(state.pathParameters['id']),
                requestId: state.pathParameters['id']!,
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.users,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageUsers, child: UserListPage()),
        ),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const _Restricted(
                canAccess: _canManageUsers, child: UserFormPage()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => _Restricted(
              canAccess: _canManageUsers,
              child: UserFormPage(
                key: ValueKey(state.pathParameters['id']),
                userId: state.pathParameters['id'],
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.auditLogs,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canViewAuditLogs, child: AuditLogListPage()),
        ),
      ),
    ],
    errorBuilder: (context, _) => PanelScaffold(
      title: 'Sayfa bulunamadı',
      body: StatusMessage(
        text: 'Aradığınız sayfa yok.',
        onRetry: () => context.go('/'),
        retryLabel: 'Ana sayfaya dön',
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    // Ana sayfadan açılan formların adresi de tarayıcı geçmişine yazılır.
    GoRouter.optionURLReflectsImperativeAPIs = true;
    widget.session.restore();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthSession>.value(value: widget.session),
        ChangeNotifierProvider<ThemeModeController>.value(
          value: widget.themeMode,
        ),
        Provider<ImagePick>.value(value: widget.pickImage),
        Provider<SheetPick>.value(value: widget.pickSheet),
        ChangeNotifierProvider<ContentRepository>(
          create: (_) => ContentRepository(widget.session),
        ),
        ChangeNotifierProvider<ObituaryRepository>(
          create: (_) => ObituaryRepository(widget.session),
        ),
        ChangeNotifierProvider<NeighborhoodRepository>(
          create: (_) => NeighborhoodRepository(widget.session),
        ),
        ChangeNotifierProvider<PharmacyRepository>(
          create: (_) => PharmacyRepository(widget.session),
        ),
        ChangeNotifierProvider<BusRouteRepository>(
          create: (_) => BusRouteRepository(widget.session),
        ),
        ChangeNotifierProvider<ApplicationGuideRepository>(
          create: (_) => ApplicationGuideRepository(widget.session),
        ),
        ChangeNotifierProvider<NotificationRepository>(
          create: (_) => NotificationRepository(widget.session),
        ),
        ChangeNotifierProvider<RequestRepository>(
          create: (_) => RequestRepository(widget.session),
        ),
        ChangeNotifierProvider<UserRepository>(
          create: (_) => UserRepository(widget.session),
        ),
        Provider<DashboardRepository>(
          create: (_) => DashboardRepository(widget.session),
        ),
        Provider<AuditLogRepository>(
          create: (_) => AuditLogRepository(widget.session),
        ),
      ],
      child: Consumer<ThemeModeController>(
        builder: (_, themeMode, __) => MaterialApp.router(
          title: 'Ağrı Belediyesi Yönetim Paneli',
          debugShowCheckedModeBanner: false,
          theme: PanelTheme.light,
          darkTheme: PanelTheme.dark,
          themeMode: themeMode.mode,
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: _router,
          builder: (_, child) => _AuthGate(child: child!),
        ),
      ),
    );
  }
}

/// Oturum açılmadan sayfaları hiç oluşturmaz. Yönlendirici adresi koruduğu
/// için girişten sonra istenen sayfa açılır.
class _AuthGate extends StatelessWidget {
  const _AuthGate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AuthSession session = context.watch<AuthSession>();

    return switch (session.status) {
      AuthStatus.restoring => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      AuthStatus.unreachable => Scaffold(
          body: Center(
            child: StatusMessage(
              text: 'Sunucuya ulaşılamadı.',
              onRetry: session.restore,
            ),
          ),
        ),
      AuthStatus.signedOut => const _OwnOverlay(
          key: ValueKey('login'),
          child: LoginPage(),
        ),
      AuthStatus.signedIn when session.user!.mustChangePassword =>
        const _OwnOverlay(
          key: ValueKey('change-password'),
          child: ChangePasswordPage(isRequired: true),
        ),
      AuthStatus.signedIn when sectionsFor(session.user!).isEmpty =>
        const _OwnOverlay(
          key: ValueKey('no-access'),
          child: PanelScaffold(
            title: 'Yönetim Paneli',
            body: Center(
              child: StatusMessage(
                text: 'Hesabınızın bu paneldeki bölümler için yetkisi yok. '
                    'Yöneticinizden yetki isteyin.',
              ),
            ),
          ),
        ),
      AuthStatus.signedIn => child,
    };
  }
}

bool _canManageContent(PanelUser user) => user.canManageContent;
bool _canManageRequests(PanelUser user) => user.canManageRequests;
bool _canManageUsers(PanelUser user) => user.canManageUsers;
bool _canViewAuditLogs(PanelUser user) => user.canViewAuditLogs;

/// Adresi elle yazan yetkisiz kullanıcıya sayfayı göstermez.
class _Restricted extends StatelessWidget {
  const _Restricted({required this.canAccess, required this.child});

  final bool Function(PanelUser user) canAccess;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isAllowed = context.select<AuthSession, bool>(
      (session) => session.user != null && canAccess(session.user!),
    );
    return isAllowed
        ? child
        : PanelScaffold(
            title: 'Yetki gerekli',
            // Menü görünür, seçili bölüm olmaz.
            section: '',
            body: Center(
              child: StatusMessage(
                text: 'Bu bölüm için yetkiniz yok.',
                onRetry: () => context.go('/'),
                retryLabel: 'Ana sayfaya dön',
              ),
            ),
          );
  }
}

/// Yönlendiricinin dışındaki sayfalara tooltip ve menülerin ihtiyaç duyduğu
/// [Navigator]'ı sağlar. Navigator ilk sayfasını koruduğundan her sayfa ayrı
/// `key` almalıdır.
class _OwnOverlay extends StatelessWidget {
  const _OwnOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Navigator(
        onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => child),
      );
}
