import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../announcements/data/repositories/announcement_repository.dart';
import '../../../application_guides/data/repositories/application_guide_repository.dart';
import '../../../city_guide/data/models/city_place.dart';
import '../../../city_guide/data/repositories/city_guide_repository.dart';
import '../../../contacts/data/contacts_content.dart';
import '../../../contacts/data/models/contact_entry.dart';
import '../../../e_municipality/data/e_municipality_content.dart';
import '../../../e_municipality/data/models/e_municipality_service.dart';
import '../../../events/data/repositories/event_repository.dart';
import '../../../home/data/home_content.dart';
import '../../../home/data/models/home_shortcut.dart';
import '../../../mayor/data/mayor_content.dart';
import '../../../news/data/repositories/news_repository.dart';
import '../../../obituaries/data/repositories/obituary_repository.dart';
import '../../../pharmacies/data/repositories/pharmacy_repository.dart';
import '../../../tenders/data/repositories/tender_repository.dart';
import '../../../transport/data/repositories/bus_route_repository.dart';
import '../models/search_result.dart';

/// Uygulama genelinde arama.
abstract interface class SearchRepository {
  /// [query] ile eşleşen sonuçlar; en iyi eşleşenler önce gelir.
  Future<List<SearchResult>> search(String query);
}

/// Uygulamadaki verilerde (hizmetler, rehberler, haberler, duyurular, etkinlikler,
/// hatlar, telefonlar, eczaneler, vefat ilanları, mahalleler) arar.
///
/// Dizin ilk aramada bir kez kurulur. Bir kaynak yüklenemezse o kaynak
/// atlanır, diğerlerinde arama sürer. Belediye sunucusunda arama yapmaz.
class LocalSearchRepository implements SearchRepository {
  LocalSearchRepository({
    required this.announcementRepository,
    required this.applicationGuideRepository,
    required this.busRouteRepository,
    required this.cityGuideRepository,
    required this.eventRepository,
    required this.newsRepository,
    required this.obituaryRepository,
    required this.pharmacyRepository,
    required this.tenderRepository,
  });

  final AnnouncementRepository announcementRepository;
  final ApplicationGuideRepository applicationGuideRepository;
  final BusRouteRepository busRouteRepository;
  final CityGuideRepository cityGuideRepository;
  final EventRepository eventRepository;
  final NewsRepository newsRepository;
  final ObituaryRepository obituaryRepository;
  final PharmacyRepository pharmacyRepository;
  final TenderRepository tenderRepository;

  Future<List<_IndexEntry>>? _index;

  @override
  Future<List<SearchResult>> search(String query) async {
    final List<String> tokens = _words(query);
    if (tokens.isEmpty) return const [];

    final List<_IndexEntry> index = await (_index ??= _buildIndex());
    final String normalizedQuery = SearchText.normalize(query);

    final List<(_IndexEntry, int)> matches = [
      for (final _IndexEntry entry in index)
        if (tokens.every(entry.matches)) (entry, entry.rank(normalizedQuery)),
    ];
    // Önce bölüm sırası, bölüm içinde başlığı daha iyi eşleşen.
    matches.sort((a, b) {
      final int byCategory =
          a.$1.result.category.index.compareTo(b.$1.result.category.index);
      return byCategory != 0 ? byCategory : a.$2.compareTo(b.$2);
    });
    return [for (final (_IndexEntry entry, _) in matches) entry.result];
  }

  Future<List<_IndexEntry>> _buildIndex() async {
    final List<List<SearchResult>> sources = await Future.wait([
      Future.value(_staticResults()),
      _safely(_applicationGuides),
      _safely(_announcements),
      _safely(_news),
      _safely(_events),
      _safely(_tenders),
      _safely(_busRoutes),
      _safely(_pharmacies),
      _safely(_obituaries),
      _safely(_places),
    ]);
    return [
      for (final List<SearchResult> source in sources)
        for (final SearchResult result in source) _IndexEntry(result),
    ];
  }

  static Future<List<SearchResult>> _safely(
    Future<List<SearchResult>> Function() load,
  ) async {
    try {
      return await load();
    } on Object {
      return const [];
    }
  }

  List<SearchResult> _staticResults() {
    final Set<String> seenRoutes = {};
    return [
      for (final HomeShortcut item in [
        ...HomeContent.eServices,
        ...HomeContent.cityGuide,
        ...HomeContent.aboutCity,
      ])
        if (seenRoutes.add(item.route))
          SearchResult(
            title: item.title,
            subtitle: item.subtitle,
            category: SearchCategory.services,
            icon: item.icon,
            route: item.route,
          ),
      const SearchResult(
        title: MayorContent.name,
        subtitle: '${MayorContent.title} · Özgeçmiş',
        category: SearchCategory.services,
        icon: Icons.person_outline,
        route: AppRoutes.mayor,
        keywords: 'başkan eş başkan özgeçmiş',
      ),
      const SearchResult(
        title: 'Beyaz Masa',
        subtitle: 'Talep, şikayet ve önerileriniz',
        category: SearchCategory.services,
        route: AppRoutes.whiteDesk,
        keywords: 'talep şikayet öneri başvuru taleplerim takip kodu sorgula',
      ),
      const SearchResult(
        title: 'Yeni Talep Oluştur',
        subtitle: 'Beyaz Masa',
        category: SearchCategory.services,
        route: AppRoutes.whiteDeskNew,
        keywords: 'talep şikayet arıza bildir çukur çöp aydınlatma',
      ),
      const SearchResult(
        title: 'QR ile Biniş',
        subtitle: 'Otobüste okutulacak QR kod',
        category: SearchCategory.transport,
        route: AppRoutes.qr,
        keywords: 'qr kod ulaşım kart bakiye otobüs',
      ),
      for (final EMunicipalityGroup group in EMunicipalityContent.groups)
        for (final EMunicipalityService service in group.services)
          SearchResult(
            title: service.title,
            subtitle: '${group.title} · ${service.portal.label}',
            category: SearchCategory.services,
            icon: service.icon,
            externalUri: service.uri,
            keywords: 'e-belediye vergi',
          ),
      for (final ContactEntry contact in [
        ...ContactsContent.municipalHotlines,
        ...ContactsContent.departments,
        ...ContactsContent.publicServices,
      ])
        SearchResult(
          title: contact.title,
          subtitle: [contact.subtitle, contact.phone].nonNulls.join(' · '),
          category: SearchCategory.contacts,
          icon: contact.icon,
          phone: contact.phone,
          keywords: 'telefon ara numara',
        ),
    ];
  }

  Future<List<SearchResult>> _applicationGuides() async => [
        for (final ApplicationGuide guide
            in await applicationGuideRepository.fetchAll())
          SearchResult(
            title: guide.title,
            subtitle: guide.summary ?? 'Başvuru Rehberi',
            category: SearchCategory.services,
            icon: Icons.description_outlined,
            route: AppRoutes.applicationGuide(guide.id),
            keywords: 'başvuru rehberi belge evrak '
                '${guide.sections.map((section) => section.title).join(' ')}',
          ),
      ];

  Future<List<SearchResult>> _announcements() async => [
        for (final Announcement item in await announcementRepository.fetchAll())
          SearchResult(
            title: item.title,
            subtitle: '${item.category.label} · '
                '${DateFormatter.long(item.publishedAt)}',
            category: SearchCategory.announcements,
            route: AppRoutes.announcementDetail(item.id),
            keywords: item.summary,
          ),
      ];

  Future<List<SearchResult>> _news() async => [
        for (final NewsArticle item in await newsRepository.fetchAll())
          SearchResult(
            title: item.title,
            subtitle: '${item.category.label} · '
                '${DateFormatter.long(item.publishedAt)}',
            category: SearchCategory.news,
            route: AppRoutes.newsDetail(item.id),
            keywords: item.summary ?? '',
          ),
      ];

  Future<List<SearchResult>> _events() async => [
        for (final Event item in await eventRepository.fetchUpcoming())
          SearchResult(
            title: item.title,
            subtitle: '${DateFormatter.long(item.startsAt)} · ${item.venue}',
            category: SearchCategory.events,
            route: AppRoutes.eventDetail(item.id),
            keywords: item.category.label,
          ),
      ];

  Future<List<SearchResult>> _tenders() async => [
        for (final Tender item in await tenderRepository.fetchAll())
          SearchResult(
            title: item.title,
            subtitle: 'Yayın: ${DateFormatter.long(item.publishedAt)}',
            category: SearchCategory.tenders,
            route: AppRoutes.tenderDetail(item.id),
            keywords: 'ihale ilan ${item.number ?? ''} ${item.summary ?? ''}',
          ),
      ];

  Future<List<SearchResult>> _busRoutes() async => [
        for (final BusRouteSummary route
            in await busRouteRepository.fetchRoutes())
          SearchResult(
            title: '${route.code} · ${route.name}',
            subtitle: '${route.startPoint} – ${route.endPoint}',
            category: SearchCategory.transport,
            icon: SearchCategory.transport.icon,
            route: AppRoutes.busLine(route.id),
            keywords: 'otobüs hat güzergah durak sefer saat '
                '${route.stopNames.join(' ')}',
          ),
      ];

  Future<List<SearchResult>> _pharmacies() async {
    final DutyRoster roster = await pharmacyRepository.fetchRoster();
    return [
      for (final Pharmacy item in roster.pharmacies)
        SearchResult(
          title: item.name,
          subtitle: '${item.district.label} · ${item.address}',
          category: SearchCategory.pharmacies,
          route: AppRoutes.pharmacies,
          keywords: 'nöbetçi eczane ${item.phone}',
        ),
    ];
  }

  Future<List<SearchResult>> _obituaries() async {
    final List<Obituary> items = await obituaryRepository.fetchCurrent();
    return [
      for (final Obituary item in items)
        SearchResult(
          title: item.fullName,
          subtitle: '${item.neighborhood} · ${item.mosque}',
          category: SearchCategory.obituaries,
          route: AppRoutes.obituaries,
          keywords: 'vefat taziye cenaze ${item.cemetery}',
        ),
    ];
  }

  Future<List<SearchResult>> _places() async => [
        for (final CityPlace place
            in (await cityGuideRepository.fetchGuide()).places)
          SearchResult(
            title: place.name,
            subtitle: 'Mahallelerimiz',
            category: SearchCategory.city,
            icon: SearchCategory.city.icon,
            route: AppRoutes.cityPlaces,
            keywords: 'mahalle',
          ),
      ];

  static final RegExp _separator = RegExp(r'[^a-z0-9]+');

  static List<String> _words(String text) => SearchText.normalize(text)
      .split(_separator)
      .where((word) => word.isNotEmpty)
      .toList();
}

class _IndexEntry {
  _IndexEntry(this.result)
      : _title = SearchText.normalize(result.title),
        _words = LocalSearchRepository._words(
          '${result.title} ${result.subtitle} ${result.keywords} '
          '${result.category.label}',
        );

  final SearchResult result;
  final String _title;
  final List<String> _words;

  /// Kelime, metindeki bir kelimenin başıyla eşleşmeli. Türkçe ekler için
  /// tersi de kabul edilir: "eczaneler" araması "eczane" ile eşleşir.
  bool matches(String token) => _words.any(
        (word) =>
            word.startsWith(token) ||
            (word.length >= 3 && token.startsWith(word)),
      );

  /// Küçük değer daha iyi: başlık sorguyla başlıyorsa 0, içeriyorsa 1.
  int rank(String query) {
    if (_title.startsWith(query)) return 0;
    if (_title.contains(query)) return 1;
    return 2;
  }
}
