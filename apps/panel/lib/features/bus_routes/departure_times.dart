/// Panelde yazılan kalkış saatlerini `HH:mm` biçimine çevirir.
abstract final class DepartureTimes {
  static final RegExp _separators = RegExp(r'[\s,;]+');
  static final RegExp _time = RegExp(r'^(\d{1,2})[:.](\d{2})$');

  /// `6:30, 07.00 7:30` gibi bir listeyi okur. Saat olmayan ilk parça
  /// [invalid] olarak döner.
  static ({List<String> times, String? invalid}) parse(String text) {
    final List<String> times = [];
    for (final String part in text.split(_separators)) {
      if (part.isEmpty) continue;
      final int? minutes = _minutes(part);
      if (minutes == null) return (times: times, invalid: part);
      times.add(_format(minutes));
    }
    return (times: times, invalid: null);
  }

  /// İlk ve son sefer (dahil) arasında [interval] dakikada bir kalkış.
  /// Saatler okunamıyorsa veya aralık anlamsızsa `null` döner.
  static List<String>? every(int interval, String first, String last) {
    final int? from = _minutes(first.trim());
    final int? to = _minutes(last.trim());
    if (from == null || to == null || to < from || interval < 1) return null;
    return [
      for (int minute = from; minute <= to; minute += interval) _format(minute),
    ];
  }

  static int? _minutes(String text) {
    final RegExpMatch? match = _time.firstMatch(text);
    if (match == null) return null;
    final int hour = int.parse(match[1]!);
    final int minute = int.parse(match[2]!);
    return hour < 24 && minute < 60 ? hour * 60 + minute : null;
  }

  static String _format(int minutes) => '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
      '${'${minutes % 60}'.padLeft(2, '0')}';
}
