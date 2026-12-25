import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/application_guides/application_guide_form_page.dart';
import '../features/application_guides/application_guide_list_page.dart';
import '../features/application_guides/application_guide_repository.dart';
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
import '../features/obituaries/obituary_form_page.dart';
import '../features/obituaries/obituary_list_page.dart';
import '../features/obituaries/obituary_repository.dart';
import '../features/pharmacies/duty_form_page.dart';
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
import 'routes.dart';

/// Panelin kök widget'ı. Oturum durumu hangi ekranın açılacağını belirler.
class PanelApp extends StatefulWidget {
  const PanelApp({
    super.key,
    required this.session,
    this.pickImage = pickImageFromDevice,
  });

  final AuthSession session;
  final ImagePick pickImage;

  @override
  State<PanelApp> createState() => _PanelAppState();
}

class _PanelAppState extends State<PanelApp> {
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, __) => const _Home()),
      for (final ContentType type in ContentType.values)
        GoRoute(
          path: type.route,
          pageBuilder: (_, state) => NoTransitionPage(
            key: state.pageKey,
            child: _Restricted(
                canAccess: _canManageContent,
                child: ContentListPage(type: type)),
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
        path: PanelRoutes.requests,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _Restricted(
              canAccess: _canManageRequests, child: RequestListPage()),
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
        Provider<ImagePick>.value(value: widget.pickImage),
        ChangeNotifierProvider<ContentRepository>(
          create: (_) => ContentRepository(widget.session),
        ),
        ChangeNotifierProvider<ObituaryRepository>(
          create: (_) => ObituaryRepository(widget.session),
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
        ChangeNotifierProvider<RequestRepository>(
          create: (_) => RequestRepository(widget.session),
        ),
        ChangeNotifierProvider<UserRepository>(
          create: (_) => UserRepository(widget.session),
        ),
      ],
      child: MaterialApp.router(
        title: 'Ağrı Belediyesi Yönetim Paneli',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
        builder: (_, child) => _AuthGate(child: child!),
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

/// Kullanıcının görebildiği ilk bölümü açar. [_AuthGate] bu sayfayı yalnızca
/// bölümü olan bir oturumla oluşturur.
class _Home extends StatefulWidget {
  const _Home();

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final PanelUser? user = context.read<AuthSession>().user;
      if (user != null) context.go(sectionsFor(user).first.route);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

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
