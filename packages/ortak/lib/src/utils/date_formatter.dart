/// Ek paket gerektirmeyen basit Türkçe tarih biçimlendirici.
abstract final class DateFormatter {
  static const List<String> _months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const List<String> _shortMonths = [
    'OCA',
    'ŞUB',
    'MAR',
    'NİS',
    'MAY',
    'HAZ',
    'TEM',
    'AĞU',
    'EYL',
    'EKİ',
    'KAS',
    'ARA',
  ];

  static const List<String> _weekdays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  /// Örnek: `Çarşamba`
  static String weekday(DateTime date) => _weekdays[date.weekday - 1];

  /// Örnek: `09 Aralık 2026`. Başka dil için o dilin [months] adları verilir.
  static String long(DateTime date, {List<String> months = _months}) =>
      '${_twoDigits(date.day)} ${months[date.month - 1]} ${date.year}';

  /// Örnek: `Aralık 2026`
  static String month(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  /// API'nin saatsiz tarih biçimi. Örnek: `2026-12-09`
  static String isoDate(DateTime date) =>
      '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';

  /// Örnek: `14:00`
  static String time(DateTime date) =>
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

  /// Örnek: `09 Aralık 2026 · 14:00`
  static String dateTime(DateTime date) => '${long(date)} · ${time(date)}';

  /// Örnek: `09 Aralık 2026 · 14:00 – 16:00`. Bitiş başka gündeyse tarihi de yazılır.
  static String range(DateTime start, DateTime? end) {
    if (end == null) return dateTime(start);
    final bool isSameDay = start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    return '${dateTime(start)} – ${isSameDay ? time(end) : dateTime(end)}';
  }

  /// Örnek: `ARA`
  static String shortMonth(DateTime date) => _shortMonths[date.month - 1];

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
