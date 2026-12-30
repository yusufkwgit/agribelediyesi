import 'package:flutter/widgets.dart';

import 'external_launcher.dart';

import '../../core/localization/app_language.dart';

abstract final class PhoneLauncher {
  static Future<void> call(BuildContext context, String phoneNumber) {
    return ExternalLauncher.open(
      context,
      Uri(scheme: 'tel', path: phoneNumber.replaceAll(' ', '')),
      errorMessage: context.tr(
        '{numara} numarası aranamadı.',
        {'numara': phoneNumber},
      ),
    );
  }
}
