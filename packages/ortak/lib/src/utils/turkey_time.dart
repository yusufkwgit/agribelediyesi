/// Etkinlik saatleri için Türkiye saati. Cihazın saat dilimi farklı olsa da
/// etkinlik, Ağrı'daki saatiyle gösterilir ve girilir.
///
/// Buradaki tarihlerin gün ve saat alanları Türkiye saatini taşır; cihaz
/// saatiyle karşılaştırılmamalıdır.
abstract final class TurkeyTime {
  // Türkiye 2016'dan beri yıl boyunca UTC+3'tür.
  static const Duration _offset = Duration(hours: 3);

  /// API'nin UTC zamanını Türkiye saatine çevirir.
  static DateTime parse(String utc) => DateTime.parse(utc).toUtc().add(_offset);

  static DateTime now() => DateTime.now().toUtc().add(_offset);

  /// Türkiye saatini API'ye gönderilecek UTC metnine çevirir.
  static String toApi(DateTime time) => DateTime.utc(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute,
      ).subtract(_offset).toIso8601String();
}
