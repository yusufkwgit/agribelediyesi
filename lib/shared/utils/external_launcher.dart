import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bağlantıyı ilgili dış uygulamada (telefon, takvim, harita) açar;
/// açılamazsa [errorMessage] bilgi mesajı olarak gösterilir.
abstract final class ExternalLauncher {
  static Future<void> open(
    BuildContext context,
    Uri uri, {
    required String errorMessage,
  }) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      launched = false;
    }

    if (!launched) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }
}
