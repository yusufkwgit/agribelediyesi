import 'package:flutter/material.dart';

/// Arama sonuçlarının gruplandığı bölümler; sonuçlar bu sırayla gösterilir.
enum SearchCategory {
  services('Hizmetler', Icons.miscellaneous_services_outlined),
  transport('Ulaşım', Icons.directions_bus_outlined),
  announcements('Duyurular', Icons.campaign_outlined),
  news('Haberler', Icons.newspaper_outlined),
  events('Etkinlikler', Icons.event_outlined),
  tenders('İhale İlanları', Icons.gavel_outlined),
  contacts('Telefonlar', Icons.call_outlined),
  pharmacies('Nöbetçi Eczaneler', Icons.local_pharmacy_outlined),
  obituaries('Vefat İlanları', Icons.local_florist_outlined),
  city('Şehir Rehberi', Icons.location_city_outlined);

  const SearchCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Tek bir arama sonucu. Dokununca [route] uygulama içinde açılır; yoksa
/// [phone] aranır ya da [externalUri] tarayıcıda açılır.
class SearchResult {
  const SearchResult({
    required this.title,
    required this.subtitle,
    required this.category,
    this.icon,
    this.route,
    this.phone,
    this.externalUri,
    this.keywords = '',
  }) : assert(
          route != null || phone != null || externalUri != null,
          'Sonucun açılacağı bir hedef olmalı.',
        );

  final String title;
  final String subtitle;
  final SearchCategory category;

  /// Verilmezse bölümün ikonu kullanılır.
  final IconData? icon;
  final String? route;
  final String? phone;
  final Uri? externalUri;

  /// Ekranda görünmeyen ama aramada eşleşen ek kelimeler.
  final String keywords;

  IconData get displayIcon => icon ?? category.icon;
}
