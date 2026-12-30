import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/localization/app_language.dart';
import 'features/account/data/account_session.dart';
import 'features/account/data/citizen_token_store.dart';
import 'features/announcements/data/repositories/announcement_repository.dart';
import 'features/application_guides/data/repositories/application_guide_repository.dart';
import 'features/events/data/repositories/event_repository.dart';
import 'features/neighborhood/data/neighborhood_repository.dart';
import 'features/news/data/repositories/news_repository.dart';
import 'features/notifications/data/repositories/notification_repository.dart';
import 'features/obituaries/data/repositories/obituary_repository.dart';
import 'features/pharmacies/data/repositories/pharmacy_repository.dart';
import 'features/tenders/data/repositories/tender_repository.dart';
import 'features/transport/data/repositories/bus_route_repository.dart';
import 'features/white_desk/data/repositories/white_desk_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Açılışta önce Türkçe görünüp dil değişmesin diye baştan okunur.
  final AppLanguage language = await LanguageProvider.readSaved();
  final ApiClient api = ApiClient(baseUrl: ApiConfig.baseUrl);
  final AccountSession account =
      AccountSession(api: api, tokenStore: const SecureTokenStore());
  runApp(
    AgriBelediyesiApp(
      initialLanguage: language,
      accountSession: account,
      announcementRepository: ApiAnnouncementRepository(api),
      applicationGuideRepository: ApiApplicationGuideRepository(api),
      busRouteRepository: ApiBusRouteRepository(api),
      eventRepository: ApiEventRepository(api),
      neighborhoodRepository: ApiNeighborhoodRepository(api),
      newsRepository: ApiNewsRepository(api),
      notificationRepository: ApiNotificationRepository(api, account: account),
      obituaryRepository: ApiObituaryRepository(api),
      pharmacyRepository: ApiPharmacyRepository(api),
      tenderRepository: ApiTenderRepository(api),
      whiteDeskRepository: ApiWhiteDeskRepository(api, account: account),
    ),
  );
}
