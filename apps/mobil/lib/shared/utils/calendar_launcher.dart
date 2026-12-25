import 'package:flutter/widgets.dart';

import 'external_launcher.dart';

/// Etkinliği, bilgileri doldurulmuş Google Takvim ekranında açar. Kayıt,
/// kullanıcı takvimde onayladığında oluşur.
abstract final class CalendarLauncher {
  /// Bitiş saati bilinmediğinde takvim kaydına verilen süre.
  static const Duration defaultDuration = Duration(hours: 1);

  static Uri buildUri({
    required String title,
    required DateTime startsAt,
    required String location,
    DateTime? endsAt,
  }) {
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': title,
      'dates': '${_format(startsAt)}/${_format(endsAt ?? startsAt.add(defaultDuration))}',
      'ctz': 'Europe/Istanbul',
      'location': location,
    });
  }

  static Future<void> addEvent(
    BuildContext context, {
    required String title,
    required DateTime startsAt,
    required String location,
    DateTime? endsAt,
  }) {
    return ExternalLauncher.open(
      context,
      buildUri(
        title: title,
        startsAt: startsAt,
        endsAt: endsAt,
        location: location,
      ),
      errorMessage: 'Takvim açılamadı.',
    );
  }

  /// Örnek: `20261219T140000`
  static String _format(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}${two(date.month)}${two(date.day)}'
        'T${two(date.hour)}${two(date.minute)}00';
  }
}
