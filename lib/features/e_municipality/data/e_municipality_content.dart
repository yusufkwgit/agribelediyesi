import 'package:flutter/material.dart';

import 'models/e_municipality_service.dart';

/// E-Belediye sekmesindeki resmi hizmet bağlantıları. Adresler belediye
/// portalının menüsünden ve e-Devlet'teki Ağrı Belediyesi sayfasından
/// alınmıştır (Aralık 2026); siteler değişirse yalnızca burası güncellenir.
abstract final class EMunicipalityContent {
  static const List<EMunicipalityGroup> groups = [
    EMunicipalityGroup(
      title: 'Borç ve Ödeme',
      services: [
        EMunicipalityService(
          title: 'Hızlı Ödeme',
          icon: Icons.payments_outlined,
          portal: ServicePortal.municipality,
          path: 'fast-payment',
        ),
        EMunicipalityService(
          title: 'Borç İşlemleri',
          icon: Icons.receipt_long_outlined,
          portal: ServicePortal.eDevlet,
          path: 'agri-belediyesi-borc-islemleri-v3',
        ),
      ],
    ),
    EMunicipalityGroup(
      title: 'Beyan ve Sicil',
      services: [
        EMunicipalityService(
          title: 'Arsa Beyanı',
          icon: Icons.crop_square,
          portal: ServicePortal.municipality,
          path: 'estate-declaration-plot',
        ),
        EMunicipalityService(
          title: 'Arazi Beyanı',
          icon: Icons.landscape_outlined,
          portal: ServicePortal.municipality,
          path: 'estate-declaration-land',
        ),
        EMunicipalityService(
          title: 'Bina Beyanı',
          icon: Icons.apartment_outlined,
          portal: ServicePortal.municipality,
          path: 'estate-declaration-building',
        ),
        EMunicipalityService(
          title: 'Çevre Temizlik Beyanı',
          icon: Icons.cleaning_services_outlined,
          portal: ServicePortal.municipality,
          path: 'ect-declaration',
        ),
        EMunicipalityService(
          title: 'Sicil Bilgileri',
          icon: Icons.badge_outlined,
          portal: ServicePortal.eDevlet,
          path: 'agri-belediyesi-sicil-sorgulama-v3',
        ),
      ],
    ),
    EMunicipalityGroup(
      title: 'Su Aboneliği ve Evrak',
      services: [
        EMunicipalityService(
          title: 'Yeni Su Aboneliği',
          icon: Icons.post_add_outlined,
          portal: ServicePortal.eDevlet,
          path: 'agri-belediyesi-yeni-abonelik-abonelik-devri-'
              'isim-degisikligi-basvurusu-ve-takibi',
        ),
        EMunicipalityService(
          title: 'Su Aboneliği İptali',
          icon: Icons.cancel_outlined,
          portal: ServicePortal.eDevlet,
          path: 'agri-belediyesi-abonelik-sozlesme-feshi-basvurusu',
        ),
        EMunicipalityService(
          title: 'Evrak Doğrulama',
          icon: Icons.verified_outlined,
          portal: ServicePortal.eDevlet,
          path: 'agri-belediyesi-ebys',
        ),
      ],
    ),
    EMunicipalityGroup(
      title: 'Kararlar ve Rayiçler',
      services: [
        EMunicipalityService(
          title: 'Meclis Kararları',
          icon: Icons.gavel_outlined,
          portal: ServicePortal.municipality,
          path: 'resolution-council-observation',
        ),
        EMunicipalityService(
          title: 'Encümen Kararları',
          icon: Icons.groups_outlined,
          portal: ServicePortal.municipality,
          // Yazım portaldaki adresle aynıdır.
          path: 'resolution-comittee-observation',
        ),
        EMunicipalityService(
          title: 'Arsa Rayiç Değerleri',
          icon: Icons.price_change_outlined,
          portal: ServicePortal.municipality,
          path: 'estate-street-valuation',
        ),
      ],
    ),
  ];
}
