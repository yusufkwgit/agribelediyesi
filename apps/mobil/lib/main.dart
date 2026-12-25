import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/announcements/data/repositories/announcement_repository.dart';
import 'features/application_guides/data/repositories/application_guide_repository.dart';
import 'features/events/data/repositories/event_repository.dart';
import 'features/news/data/repositories/news_repository.dart';
import 'features/obituaries/data/repositories/obituary_repository.dart';
import 'features/pharmacies/data/repositories/pharmacy_repository.dart';
import 'features/tenders/data/repositories/tender_repository.dart';
import 'features/transport/data/repositories/bus_route_repository.dart';
import 'features/white_desk/data/repositories/white_desk_repository.dart';

void main() {
  final ApiClient api = ApiClient(baseUrl: ApiConfig.baseUrl);
  runApp(
    AgriBelediyesiApp(
      announcementRepository: ApiAnnouncementRepository(api),
      applicationGuideRepository: ApiApplicationGuideRepository(api),
      busRouteRepository: ApiBusRouteRepository(api),
      eventRepository: ApiEventRepository(api),
      newsRepository: ApiNewsRepository(api),
      obituaryRepository: ApiObituaryRepository(api),
      pharmacyRepository: ApiPharmacyRepository(api),
      tenderRepository: ApiTenderRepository(api),
      whiteDeskRepository: ApiWhiteDeskRepository(api),
    ),
  );
}
