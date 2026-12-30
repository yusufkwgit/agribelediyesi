import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/app_language.dart';
import '../core/localization/kurmanji_delegates.dart';
import '../features/account/data/account_session.dart';
import '../features/account/data/citizen_token_store.dart';
import '../features/announcements/data/repositories/announcement_repository.dart';
import '../features/application_guides/data/repositories/application_guide_repository.dart';
import '../features/city_guide/data/repositories/city_guide_repository.dart';
import '../features/events/data/repositories/event_repository.dart';
import '../features/home/presentation/providers/home_provider.dart';
import '../features/neighborhood/data/neighborhood_repository.dart';
import '../features/neighborhood/presentation/my_neighborhood_provider.dart';
import '../features/news/data/repositories/news_repository.dart';
import '../features/notifications/data/repositories/notification_repository.dart';
import '../features/notifications/presentation/providers/notifications_provider.dart';
import '../features/obituaries/data/repositories/obituary_repository.dart';
import '../features/pharmacies/data/repositories/pharmacy_repository.dart';
import '../features/tenders/data/repositories/tender_repository.dart';
import '../features/transport/data/repositories/bus_route_repository.dart';
import '../features/transport/data/repositories/transport_repository.dart';
import '../features/white_desk/data/media_picker.dart';
import '../features/white_desk/data/repositories/white_desk_repository.dart';
import '../features/white_desk/presentation/providers/white_desk_provider.dart';
import '../shared/providers/theme_provider.dart';
import 'router/app_router.dart';

/// Uygulamanın kök widget'ı: bağımlılıklar (Provider), tema ve yönlendirme
/// burada bir araya getirilir.
class AgriBelediyesiApp extends StatefulWidget {
  const AgriBelediyesiApp({
    super.key,
    this.accountSession,
    this.announcementRepository = const MockAnnouncementRepository(),
    this.applicationGuideRepository = const MockApplicationGuideRepository(),
    this.busRouteRepository = const MockBusRouteRepository(),
    this.cityGuideRepository = const AssetCityGuideRepository(),
    this.eventRepository = const MockEventRepository(),
    this.neighborhoodRepository = const MockNeighborhoodRepository(),
    this.newsRepository = const MockNewsRepository(),
    this.obituaryRepository = const MockObituaryRepository(),
    this.pharmacyRepository = const MockPharmacyRepository(),
    this.transportRepository = const MockTransportRepository(),
    this.tenderRepository = const MockTenderRepository(),
    this.notificationRepository,
    this.whiteDeskRepository,
    this.mediaPicker = const MediaPicker(),
    this.router,
    this.initialThemeMode = ThemeMode.light,
    this.initialLanguage = AppLanguage.turkish,
  });

  /// Verilmezse kaydı olmayan bir misafir oturumu kullanılır.
  final AccountSession? accountSession;
  final AnnouncementRepository announcementRepository;
  final ApplicationGuideRepository applicationGuideRepository;
  final BusRouteRepository busRouteRepository;
  final CityGuideRepository cityGuideRepository;
  final EventRepository eventRepository;
  final NeighborhoodRepository neighborhoodRepository;
  final NewsRepository newsRepository;
  final ObituaryRepository obituaryRepository;
  final PharmacyRepository pharmacyRepository;
  final TransportRepository transportRepository;
  final TenderRepository tenderRepository;

  /// Verilmezse bellekte tutulan örnek bildirimler kullanılır.
  final NotificationRepository? notificationRepository;

  /// Verilmezse talepleri bellekte tutan örnek veri kaynağı kullanılır.
  final WhiteDeskRepository? whiteDeskRepository;
  final MediaPicker mediaPicker;

  /// Testlerde farklı başlangıç sayfası vermek için kullanılabilir.
  final GoRouter? router;

  /// Uygulama açılışındaki tema.
  final ThemeMode initialThemeMode;

  /// Uygulama açılışındaki dil.
  final AppLanguage initialLanguage;

  @override
  State<AgriBelediyesiApp> createState() => _AgriBelediyesiAppState();
}

class _AgriBelediyesiAppState extends State<AgriBelediyesiApp> {
  late final GoRouter _router = widget.router ?? AppRouter.create();
  late final WhiteDeskRepository _whiteDeskRepository =
      widget.whiteDeskRepository ?? MockWhiteDeskRepository();
  late final NotificationRepository _notificationRepository =
      widget.notificationRepository ?? MockNotificationRepository();

  late final AccountSession _account = widget.accountSession ??
      AccountSession(
        api: ApiClient(baseUrl: ApiConfig.baseUrl),
        tokenStore: MemoryTokenStore(),
      );

  @override
  void initState() {
    super.initState();
    _account.restore();
  }

  @override
  void dispose() {
    if (widget.accountSession == null) _account.dispose();
    if (widget.router == null) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AnnouncementRepository>.value(
          value: widget.announcementRepository,
        ),
        Provider<ApplicationGuideRepository>.value(
          value: widget.applicationGuideRepository,
        ),
        Provider<BusRouteRepository>.value(value: widget.busRouteRepository),
        Provider<CityGuideRepository>.value(
          value: widget.cityGuideRepository,
        ),
        Provider<EventRepository>.value(value: widget.eventRepository),
        Provider<NewsRepository>.value(value: widget.newsRepository),
        Provider<ObituaryRepository>.value(value: widget.obituaryRepository),
        Provider<PharmacyRepository>.value(value: widget.pharmacyRepository),
        Provider<TransportRepository>.value(value: widget.transportRepository),
        Provider<TenderRepository>.value(value: widget.tenderRepository),
        Provider<MediaPicker>.value(value: widget.mediaPicker),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(initialMode: widget.initialThemeMode),
        ),
        ChangeNotifierProvider<LanguageProvider>(
          create: (_) => LanguageProvider(initial: widget.initialLanguage),
        ),
        ChangeNotifierProvider<AccountSession>.value(value: _account),
        ChangeNotifierProvider<WhiteDeskProvider>(
          create: (_) => WhiteDeskProvider(
            whiteDeskRepository: _whiteDeskRepository,
            account: _account,
          )..load(),
        ),
        Provider<NotificationRepository>.value(value: _notificationRepository),
        ChangeNotifierProvider<NotificationsProvider>(
          create: (_) => NotificationsProvider(
            notificationRepository: _notificationRepository,
            account: _account,
          )..load(),
        ),
        ChangeNotifierProvider<MyNeighborhoodProvider>(
          create: (_) => MyNeighborhoodProvider(
            repository: widget.neighborhoodRepository,
          )..restore(),
        ),
        ChangeNotifierProvider<HomeProvider>(
          create: (context) => HomeProvider(
            announcementRepository: context.read<AnnouncementRepository>(),
            newsRepository: context.read<NewsRepository>(),
          )..load(),
        ),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, _) =>
            MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeProvider.mode,
          locale: languageProvider.language.locale,
          supportedLocales: [
            for (final AppLanguage language in AppLanguage.values)
              language.locale,
          ],
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: _router,
        ),
      ),
    );
  }
}
