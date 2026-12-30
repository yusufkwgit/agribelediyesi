import 'package:flutter/widgets.dart';

import 'external_launcher.dart';

import '../../core/localization/app_language.dart';

/// Verilen adrese Google Haritalar'da yol tarifi açar.
abstract final class MapLauncher {
  static Future<void> openDirections(
    BuildContext context, {
    required String destination,
  }) {
    return ExternalLauncher.open(
      context,
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destination,
      }),
      errorMessage: context.tr('Harita açılamadı.'),
    );
  }
}
