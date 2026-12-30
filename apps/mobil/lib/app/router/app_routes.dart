/// Uygulamadaki tüm sayfa yolları tek yerden yönetilir.
abstract final class AppRoutes {
  // Alt menü sekmeleri
  static const String home = '/';
  static const String whiteDesk = '/beyaz-masa';
  static const String whiteDeskNew = '$whiteDesk/yeni';
  static const String qr = '/qr';
  static const String city = '/sehir';
  static const String profile = '/profil';

  // Vatandaş hesabı
  static const String login = '$profile/giris';
  static const String register = '$profile/kayit';
  static const String forgotPassword = '$profile/sifremi-unuttum';
  static const String changePassword = '$profile/sifre-degistir';
  static const String deleteAccount = '$profile/hesabi-sil';
  static const String privacyNotice = '$profile/kvkk';
  static const String notificationPreferences = '$profile/bildirim-tercihleri';

  // Modül sayfaları
  static const String myNeighborhood = '/mahallem';
  static const String news = '/haberler';
  static const String announcements = '/duyurular';
  static const String events = '/etkinlikler';
  static const String obituaries = '/vefat-ilanlari';
  static const String pharmacies = '/nobetci-eczaneler';
  static const String contacts = '/rehber';
  static const String transport = '/ulasim';
  static const String eMunicipality = '/e-belediye';
  static const String applicationGuides = '/basvuru-rehberi';
  static String applicationGuide(String id) => '$applicationGuides/$id';
  static const String mayor = '/baskan';
  static const String tenders = '/ihale-ilanlari';

  // Ağrı'yı Tanıyın
  static const String cityInfo = '/agriyi-taniyin';
  static const String cityPlaces = '/mahalleler';
  static const String cityPhotos = '/eski-fotograflar';

  // Diğer
  static const String notifications = '/bildirimler';
  static const String search = '/arama';
  static const String services = '/hizmetler';

  static String newsDetail(String id) => '$news/$id';

  static String announcementDetail(String id) => '$announcements/$id';

  static String eventDetail(String id) => '$events/$id';

  static String cityTopic(String id) => '$cityInfo/$id';

  static String tenderDetail(String id) => '$tenders/$id';

  static String busLine(String id) => '$transport/hat/$id';

  static String whiteDeskRequest(String trackingCode) =>
      '$whiteDesk/talep/$trackingCode';

  static String service(String slug) => '$services/$slug';

  static String searchFor(String query) =>
      Uri(path: search, queryParameters: {'q': query}).toString();
}
