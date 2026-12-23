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

  /// Örnek: `09 Aralık 2026`
  static String long(DateTime date) =>
      '${_twoDigits(date.day)} ${_months[date.month - 1]} ${date.year}';

  /// Örnek: `14:00`
  static String time(DateTime date) =>
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

  /// Örnek: `ARA`
  static String shortMonth(DateTime date) => _shortMonths[date.month - 1];

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
