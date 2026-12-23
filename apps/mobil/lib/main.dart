import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/announcements/data/repositories/announcement_repository.dart';

void main() {
  final ApiClient api = ApiClient(baseUrl: ApiConfig.baseUrl);
  runApp(
    AgriBelediyesiApp(
      announcementRepository: ApiAnnouncementRepository(api),
    ),
  );
}
