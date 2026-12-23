import '../../../core/constants/app_constants.dart';

/// Belediye başkanı bilgileri. Özgeçmiş, belediyenin resmi sitesindeki
/// "Özgeçmiş" sayfasından alınmıştır.
abstract final class MayorContent {
  static const String name = 'Hazal Aras';
  static const String title = 'Belediye Başkanı';

  /// Resmi sitede kullanılan unvan.
  static const String officialTitle = 'Ağrı Belediye Eş Başkanı';
  static const String photo = AppAssets.mayorPhoto;

  static final Uri source =
      Uri.https('www.agri.bel.tr', '/sayfa/baskanin-ozgecmisi/');

  static const List<String> biography = [
    "Hazal Aras; 1975 yılında Ağrı'da dünyaya gelen Hazal Aras, İnönü "
        'Üniversitesi İktisat İdari Bilimler Fakültesi Bölümü ve Anadolu '
        'Üniversitesi Sosyoloji Bölümlerinden mezun oldu.',
    '2004 Yerel Seçimlerde Ağrı DEHAP İl Genel Meclis Üyeliğine seçildi. '
        'Yine 2004 yılında gerçekleşen DEHAP Kongresinde DEHAP Parti Meclis '
        "Üyeliğine getirildi. Ardından DTP Ağrı İl Kongresi'nde il "
        "yöneticiliğine, DTP 1. Olağan Kongresi'nde ise PM üyeliğine seçildi.",
    "8 Mart 2012 Dünya Emekçi Kadınlar Günü aktiviteleri için Doğubayazıt'ta "
        'yürüttüğü çalışmalarından dolayı tutuklandı. Tahliye edildikten '
        "sonra Kadın Siyaset Akademisi'nde çalışmalarını sürdürdü.",
    "Hazal Aras, 31 Mart 2014 Yerel Seçimlerinde HDP'den Ağrı'nın Diyadin "
        'İlçe Belediye Eş Başkanı seçildi. Başarılı çalışmaları ile dikkat '
        'çeken Aras, görev süresini tamamlayamadan kayyum atanması sebebiyle '
        'görevden el çektirilmişti.',
    'Hazal Aras 31 Mart 2024 yılında yapılacak olan Mahalli İdareler '
        "seçimlerinde DEM Parti'nin Ağrı Belediyesi Eş Başkan Adayı olarak "
        'açıklandı.',
    '31 Mart yerel seçimleri ile Ağrı Belediye Eş Başkanı olarak göreve '
        'geldi.',
  ];
}
