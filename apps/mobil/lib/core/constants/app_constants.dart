/// Uygulama genelinde kullanılan sabit metin ve değerler.
abstract final class AppConstants {
  static const String appName = 'Ağrı Belediyesi';
  static const String appSlogan = 'Vatandaş Hizmet Portalı';

  /// Beyaz Masa çağrı hattı.
  static const String whiteDeskPhone = '153';

  /// Belediye santrali.
  static const String switchboardPhone = '04722151190';
  static const String switchboardPhoneDisplay = '0472 215 11 90';

  /// Su arıza hattı.
  static const String waterFaultPhone = '185';
}

/// Uygulamayla gelen görsel ve veri dosyalarının yolları.
abstract final class AppAssets {
  static const String logo = 'assets/images/logo.png';
  static const String heroMountain = 'assets/images/agri_dagi.png';
  static const String mayorPhoto = 'assets/images/baskan_hazal_aras.jpg';

  /// Ana sayfanın soluk arka plan görseli (İshak Paşa Sarayı).
  static const String homeBackground =
      'assets/data/fotograflar/ishak_pasa_arka_plan.jpg';
  static const String cityGuide = 'assets/data/city_guide.json';
  static const String eventPanel = 'assets/images/etkinlik.png';
  static const String newsPark = 'assets/images/image_1.png';
  static const String newsWaterLine = 'assets/images/image_2.png';
}
