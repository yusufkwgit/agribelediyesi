import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/auth/auth_session.dart';
import 'platform/platform.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    PanelApp(
      session: AuthSession(
        api: ApiClient(
          baseUrl: ApiConfig.baseUrl,
          httpClient: createHttpClient(),
        ),
        tokenStore: createTokenStore(),
      ),
    ),
  );
}
