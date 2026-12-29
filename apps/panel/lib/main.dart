import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/theme_mode_controller.dart';
import 'features/auth/auth_session.dart';
import 'platform/platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ThemeModeController themeMode =
      ThemeModeController(createThemeModeStore());
  // Koyu modu seçen kullanıcı açılışta açık ekran görmesin.
  await themeMode.load();
  runApp(
    PanelApp(
      themeMode: themeMode,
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
