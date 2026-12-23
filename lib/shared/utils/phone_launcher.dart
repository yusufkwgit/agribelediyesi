import 'package:flutter/widgets.dart';

import 'external_launcher.dart';

abstract final class PhoneLauncher {
  static Future<void> call(BuildContext context, String phoneNumber) {
    return ExternalLauncher.open(
      context,
      Uri(scheme: 'tel', path: phoneNumber.replaceAll(' ', '')),
      errorMessage: '$phoneNumber numarası aranamadı.',
    );
  }
}
