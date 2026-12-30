import 'package:flutter/material.dart';

import '../../../app/router/app_routes.dart';
import 'models/home_shortcut.dart';
import 'models/municipality_stat.dart';

/// Ana sayfa ve şehir rehberindeki sabit kısayol içerikleri.
abstract final class HomeContent {
  /// "E-Belediye İşlemleri" kartları.
  static final List<HomeShortcut> eServices = [
    const HomeShortcut(
      slug: 'e-belediye',
      title: 'E-Belediye',
      subtitle: 'Vergi, su faturası ve borç',
      icon: Icons.account_balance_outlined,
      route: AppRoutes.eMunicipality,
    ),
    const HomeShortcut(
      slug: 'basvuru-rehberi',
      title: 'Başvuru Rehberi',
      subtitle: 'Gerekli belgeler ve başvuru adımları',
      icon: Icons.description_outlined,
      route: AppRoutes.applicationGuides,
    ),
    const HomeShortcut(
      slug: 'otobus-guzergahlari',
      title: 'Otobüs Hatları',
      subtitle: 'Hatlar, duraklar ve saatler',
      icon: Icons.directions_bus_outlined,
      route: AppRoutes.transport,
    ),
    const HomeShortcut(
      slug: 'nobetci-eczane',
      title: 'Nöbetçi Eczane',
      subtitle: 'Merkez & İlçeler',
      icon: Icons.local_pharmacy_outlined,
      route: AppRoutes.pharmacies,
    ),
    const HomeShortcut(
      slug: 'ihale-ilanlari',
      title: 'İhale İlanları',
      subtitle: 'Kiralama, satış ve yapım ihaleleri',
      icon: Icons.gavel_outlined,
      route: AppRoutes.tenders,
    ),
    const HomeShortcut(
      slug: 'haberler',
      title: 'Haberler',
      subtitle: 'Belediyeden güncel haberler',
      icon: Icons.newspaper_outlined,
      route: AppRoutes.news,
    ),
  ];

  /// "Rakamlarla Belediyemiz" sayıları; belediye sitesinin ana sayfasından
  /// alınmıştır (21 Aralık 2026).
  static const List<MunicipalityStat> statistics = [
    MunicipalityStat(
      value: 121,
      label: 'Araç Filosu',
      icon: Icons.agriculture_outlined,
    ),
    MunicipalityStat(
      value: 44,
      label: 'Yeşil Alan',
      icon: Icons.park_outlined,
    ),
    MunicipalityStat(
      value: 94,
      label: 'Ulaşım Aracı',
      icon: Icons.directions_bus_outlined,
    ),
  ];

  /// "Şehir" sekmesindeki modül bağlantıları.
  static const List<HomeShortcut> cityGuide = [
    HomeShortcut(
      slug: 'mahallem',
      title: 'Mahallem',
      subtitle: 'Yol durumu, su kesintisi ve kış uyarıları',
      icon: Icons.ac_unit,
      route: AppRoutes.myNeighborhood,
    ),
    HomeShortcut(
      slug: 'haberler',
      title: 'Haberler',
      subtitle: 'Belediyeden güncel haberler',
      icon: Icons.newspaper_outlined,
      route: AppRoutes.news,
    ),
    HomeShortcut(
      slug: 'duyurular',
      title: 'Duyurular',
      subtitle: 'Resmi duyuru ve bilgilendirmeler',
      icon: Icons.campaign_outlined,
      route: AppRoutes.announcements,
    ),
    HomeShortcut(
      slug: 'etkinlikler',
      title: 'Etkinlikler',
      subtitle: 'Kültür, sanat ve sosyal etkinlikler',
      icon: Icons.event_outlined,
      route: AppRoutes.events,
    ),
    HomeShortcut(
      slug: 'vefat-ilanlari',
      title: 'Vefat İlanları',
      subtitle: 'Vefat ve taziye duyuruları',
      icon: Icons.local_florist_outlined,
      route: AppRoutes.obituaries,
    ),
    HomeShortcut(
      slug: 'ihale-ilanlari',
      title: 'İhale İlanları',
      subtitle: 'Kiralama, satış ve yapım ihaleleri',
      icon: Icons.gavel_outlined,
      route: AppRoutes.tenders,
    ),
    HomeShortcut(
      slug: 'nobetci-eczaneler',
      title: 'Nöbetçi Eczaneler',
      subtitle: 'Merkez ve ilçeler',
      icon: Icons.local_pharmacy_outlined,
      route: AppRoutes.pharmacies,
    ),
    HomeShortcut(
      slug: 'rehber',
      title: 'Önemli Telefonlar',
      subtitle: 'Belediye birimleri ve acil hatlar',
      icon: Icons.contact_phone_outlined,
      route: AppRoutes.contacts,
    ),
  ];

  /// "Şehir" sekmesindeki "Ağrı'yı Tanıyın" bağlantıları.
  static final List<HomeShortcut> aboutCity = [
    HomeShortcut(
      slug: 'tarihce',
      title: 'Tarihçe',
      subtitle: 'Medeniyetler ve şehrin geçmişi',
      icon: Icons.history_edu_outlined,
      route: AppRoutes.cityTopic('tarihce'),
    ),
    HomeShortcut(
      slug: 'cografi-konum',
      title: 'Coğrafi Konum',
      subtitle: 'Konum, iklim ve ulaşım',
      icon: Icons.map_outlined,
      route: AppRoutes.cityTopic('cografi-konum'),
    ),
    HomeShortcut(
      slug: 'ekonomik-durum',
      title: 'Ekonomik Durum',
      subtitle: 'Tarım, hayvancılık ve sanayi',
      icon: Icons.trending_up,
      route: AppRoutes.cityTopic('ekonomik-durum'),
    ),
    HomeShortcut(
      slug: 'kultur-sanat',
      title: 'Kültür Sanat',
      subtitle: 'Edebiyat, efsaneler ve halk şairleri',
      icon: Icons.palette_outlined,
      route: AppRoutes.cityTopic('kultur-sanat'),
    ),
    HomeShortcut(
      slug: 'turizm',
      title: 'Turizm',
      subtitle: 'Kaplıca, yayla, dağ ve inanç turizmi',
      icon: Icons.landscape_outlined,
      route: AppRoutes.cityTopic('turizm'),
    ),
    const HomeShortcut(
      slug: 'mahalleler',
      title: 'Mahallelerimiz',
      subtitle: 'Mahalle listesi ve nüfus bilgileri',
      icon: Icons.holiday_village_outlined,
      route: AppRoutes.cityPlaces,
    ),
    const HomeShortcut(
      slug: 'eski-fotograflar',
      title: 'Eski Fotoğraflarla Ağrı',
      subtitle: 'Geçmişten şehir manzaraları',
      icon: Icons.photo_library_outlined,
      route: AppRoutes.cityPhotos,
    ),
  ];

  /// Slug ile e-belediye hizmetini bulur; bulunamazsa `null` döner.
  static HomeShortcut? findService(String slug) {
    for (final HomeShortcut item in eServices) {
      if (item.slug == slug) return item;
    }
    return null;
  }
}
