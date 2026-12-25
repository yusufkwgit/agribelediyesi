import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/auth/auth_session.dart';
import '../features/auth/change_password_page.dart';
import '../features/auth/login_page.dart';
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
    initialLocation: '/duyurular',
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/duyurular'),
      for (final ContentType type in ContentType.values)
        GoRoute(
          path: type.route,
          pageBuilder: (_, state) => NoTransitionPage(
            key: state.pageKey,
            child: ContentListPage(type: type),
          ),
          routes: [
            GoRoute(
              path: 'yeni',
              builder: (_, __) => ContentFormPage(type: type),
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => ContentFormPage(
                key: ValueKey(state.pathParameters['id']),
                type: type,
                itemId: state.pathParameters['id'],
              ),
            ),
          ],
        ),
      GoRoute(
        path: PanelRoutes.obituaries,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ObituaryListPage(),
        ),
        routes: [
          GoRoute(path: 'yeni', builder: (_, __) => const ObituaryFormPage()),
          GoRoute(
            path: ':id',
            builder: (_, state) => ObituaryFormPage(
              key: ValueKey(state.pathParameters['id']),
              itemId: state.pathParameters['id'],
            ),
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.duties,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const DutyListPage(),
        ),
        routes: [
          GoRoute(
            path: 'gun/:date',
            builder: (_, state) => DutyFormPage(
              key: ValueKey(state.pathParameters['date']),
              date: DateTime.tryParse(state.pathParameters['date']!),
            ),
          ),
          GoRoute(
            path: 'eczaneler',
            builder: (_, __) => const PharmacyListPage(),
            routes: [
              GoRoute(
                path: 'yeni',
                builder: (_, __) => const PharmacyFormPage(),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) => PharmacyFormPage(
                  key: ValueKey(state.pathParameters['id']),
                  itemId: state.pathParameters['id'],
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: PanelRoutes.users,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _AdminOnly(child: UserListPage()),
        ),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const _AdminOnly(child: UserFormPage()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => _AdminOnly(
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
        onRetry: () => context.go('/duyurular'),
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

/// Adresi elle yazan yetkisiz kullanıcıya formu göstermez.
class _AdminOnly extends StatelessWidget {
  const _AdminOnly({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isAllowed = context.select<AuthSession, bool>(
      (session) => session.user?.canManageUsers ?? false,
    );
    return isAllowed
        ? child
        : const PanelScaffold(
            title: 'Kullanıcılar',
            section: PanelRoutes.users,
            body: Center(
              child: StatusMessage(
                text: 'Bu bölüm yalnızca yöneticilere açık.',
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
