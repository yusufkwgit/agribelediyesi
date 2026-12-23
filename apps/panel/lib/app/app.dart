import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/announcements/admin_announcement_repository.dart';
import '../features/announcements/announcement_form_page.dart';
import '../features/announcements/announcement_list_page.dart';
import '../features/auth/auth_session.dart';
import '../features/auth/login_page.dart';
import 'panel_scaffold.dart';

/// Panelin kök widget'ı. Oturum durumu hangi ekranın açılacağını belirler.
class PanelApp extends StatefulWidget {
  const PanelApp({super.key, required this.session});

  final AuthSession session;

  @override
  State<PanelApp> createState() => _PanelAppState();
}

class _PanelAppState extends State<PanelApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/duyurular',
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/duyurular'),
      GoRoute(
        path: '/duyurular',
        builder: (_, __) => const AnnouncementListPage(),
        routes: [
          GoRoute(
            path: 'yeni',
            builder: (_, __) => const AnnouncementFormPage(),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => AnnouncementFormPage(
              key: ValueKey(state.pathParameters['id']),
              announcementId: state.pathParameters['id'],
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
        ChangeNotifierProvider<AdminAnnouncementRepository>(
          create: (_) => AdminAnnouncementRepository(widget.session),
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
      AuthStatus.signedIn when !session.user!.canManageContent =>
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
