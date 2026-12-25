import 'dart:async';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/application_guides/data/repositories/application_guide_repository.dart';
import 'package:agri_belediyesi/features/announcements/data/repositories/announcement_repository.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_guide.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_place.dart';
import 'package:agri_belediyesi/features/city_guide/data/repositories/city_guide_repository.dart';
import 'package:agri_belediyesi/features/events/data/repositories/event_repository.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:agri_belediyesi/features/obituaries/data/repositories/obituary_repository.dart';
import 'package:agri_belediyesi/features/pharmacies/data/repositories/pharmacy_repository.dart';
import 'package:agri_belediyesi/features/search/data/models/search_result.dart';
import 'package:agri_belediyesi/features/search/data/repositories/search_repository.dart';
import 'package:agri_belediyesi/features/search/presentation/providers/search_provider.dart';
import 'package:agri_belediyesi/features/search/presentation/widgets/search_result_tile.dart';
import 'package:agri_belediyesi/features/tenders/data/repositories/tender_repository.dart';
import 'package:agri_belediyesi/features/transport/data/repositories/bus_route_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCityGuideRepository implements CityGuideRepository {
  const _FakeCityGuideRepository();

  @override
  Future<CityGuide> fetchGuide() async => const CityGuide(
        topics: [],
        places: [CityPlace(name: 'Fırat Mahallesi', population: 1200)],
      );
}

class _BrokenCityGuideRepository implements CityGuideRepository {
  @override
  Future<CityGuide> fetchGuide() => Future.error(Exception('dosya yok'));
}

/// Sonuçları testin istediği anda döndürür.
class _ControlledSearchRepository implements SearchRepository {
  final Map<String, Completer<List<SearchResult>>> pending = {};

  @override
  Future<List<SearchResult>> search(String query) =>
      (pending[query] = Completer<List<SearchResult>>()).future;
}

LocalSearchRepository buildRepository({
  CityGuideRepository cityGuide = const _FakeCityGuideRepository(),
}) =>
    LocalSearchRepository(
      announcementRepository: const MockAnnouncementRepository(),
      cityGuideRepository: cityGuide,
      eventRepository: const MockEventRepository(),
      newsRepository: const MockNewsRepository(),
      obituaryRepository: const MockObituaryRepository(),
      pharmacyRepository: const MockPharmacyRepository(),
      applicationGuideRepository: const MockApplicationGuideRepository(),
      busRouteRepository: const MockBusRouteRepository(),
      tenderRepository: const MockTenderRepository(),
    );

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const AgriBelediyesiApp(
      cityGuideRepository: _FakeCityGuideRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> searchFromHome(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

List<String> captureLaunches(WidgetTester tester) {
  const MethodChannel channel = MethodChannel(
    'plugins.flutter.io/url_launcher',
  );
  final List<String> urls = [];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    if (call.method == 'launch') {
      urls.add((call.arguments as Map<Object?, Object?>)['url']! as String);
    }
    return true;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return urls;
}

void main() {
  group('LocalSearchRepository', () {
    test('Türkçe büyük/küçük harfe duyarsızdır', () async {
      final LocalSearchRepository repository = buildRepository();
      final List<SearchResult> upper = await repository.search('ECZANE');
      final List<SearchResult> lower = await repository.search('eczane');

      expect(upper, isNotEmpty);
      expect(
        [for (final SearchResult r in upper) r.title],
        [for (final SearchResult r in lower) r.title],
      );
      expect(
        upper.map((r) => r.category),
        contains(SearchCategory.pharmacies),
      );
    });

    test('ekli kelimeler ve birden çok kelime eşleşir', () async {
      final LocalSearchRepository repository = buildRepository();

      final List<SearchResult> water = await repository.search('su arızası');
      final SearchResult fault = water.firstWhere((r) => r.title == 'Su Arıza');
      expect(fault.phone, '185');

      final List<SearchResult> plural = await repository.search('eczaneler');
      expect(plural.map((r) => r.title), contains('Nöbetçi Eczane'));
    });

    test('her kaynaktan sonuç bölüm sırasıyla gelir', () async {
      final LocalSearchRepository repository = buildRepository();

      Future<Set<SearchCategory>> categoriesOf(String query) async => {
            for (final SearchResult r in await repository.search(query))
              r.category,
          };

      expect(
          await categoriesOf('havalimanı'), contains(SearchCategory.transport));
      expect(
          await categoriesOf('vergi'), contains(SearchCategory.announcements));
      expect(await categoriesOf('fırat'), contains(SearchCategory.city));
      expect(
          await categoriesOf('hızlı ödeme'), contains(SearchCategory.services));

      final List<SearchResult> results = await repository.search('su');
      final List<int> order = [for (final r in results) r.category.index];
      expect(order, [...order]..sort());
    });

    test('E-Belediye hizmetleri resmi siteyi açar', () async {
      final List<SearchResult> results =
          await buildRepository().search('hızlı ödeme');
      final SearchResult payment =
          results.firstWhere((r) => r.title == 'Hızlı Ödeme');
      expect(payment.externalUri?.host, 'ebelediye.agri.bel.tr');
      expect(payment.route, isNull);
    });

    test('yüklenemeyen kaynak atlanır, diğerlerinde aranır', () async {
      final LocalSearchRepository repository = buildRepository(
        cityGuide: _BrokenCityGuideRepository(),
      );
      expect(
        (await repository.search('fırat')).map((r) => r.category),
        isNot(contains(SearchCategory.city)),
      );
      expect(await repository.search('duyuru'), isNotEmpty);
    });

    test('boş sorgu ve eşleşmeyen sorgu sonuç vermez', () async {
      final LocalSearchRepository repository = buildRepository();
      expect(await repository.search('   '), isEmpty);
      expect(await repository.search('xyzqw'), isEmpty);
    });
  });

  group('SearchProvider', () {
    test('geç gelen eski sonuç yenisini ezmez', () async {
      final _ControlledSearchRepository repository =
          _ControlledSearchRepository();
      final SearchProvider provider =
          SearchProvider(searchRepository: repository);

      final Future<void> first = provider.search('su');
      final Future<void> second = provider.search('eczane');
      const SearchResult pharmacy = SearchResult(
        title: 'Şifa Eczanesi',
        subtitle: '',
        category: SearchCategory.pharmacies,
        route: '/nobetci-eczaneler',
      );
      repository.pending['eczane']!.complete([pharmacy]);
      await second;
      repository.pending['su']!.complete(const []);
      await first;

      expect(provider.query, 'eczane');
      expect(provider.results, [pharmacy]);
      expect(provider.isLoading, isFalse);
    });

    test('hata durumunda mesaj gösterir', () async {
      final _ControlledSearchRepository repository =
          _ControlledSearchRepository();
      final SearchProvider provider =
          SearchProvider(searchRepository: repository);

      final Future<void> search = provider.search('su');
      repository.pending['su']!.completeError(Exception('hata'));
      await search;
      expect(provider.errorMessage, 'Arama yapılamadı.');
      expect(provider.results, isEmpty);
    });
  });

  group('Arama ekranı', () {
    testWidgets('sonuçlar bölümlere ayrılır, sonuçtan geri dönülür', (
      tester,
    ) async {
      await pumpApp(tester);
      await searchFromHome(tester, 'eczane');

      expect(find.textContaining('"eczane" için'), findsOneWidget);
      expect(find.textContaining('Nöbetçi Eczaneler ('), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.text('Şifa Eczanesi'));
      await tester.pumpAndSettle();
      expect(find.text('Yol Tarifi'), findsWidgets);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"eczane" için'), findsOneWidget);
    });

    testWidgets('yazdıkça sonuçlar güncellenir', (tester) async {
      await pumpApp(tester);
      await searchFromHome(tester, '');
      expect(find.text('Sık arananlar'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'havalimanı');
      await tester.pumpAndSettle();
      expect(find.textContaining('Ulaşım ('), findsOneWidget);
      expect(find.text('Sık arananlar'), findsNothing);
    });

    testWidgets('öneriye dokununca aranır', (tester) async {
      await pumpApp(tester);
      await searchFromHome(tester, '');

      await tester.tap(find.widgetWithText(ActionChip, 'Beyaz Masa'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"Beyaz Masa" için'), findsOneWidget);
      expect(find.byType(SearchResultTile), findsWidgets);
    });

    testWidgets('telefon sonucu aranır', (tester) async {
      final List<String> urls = captureLaunches(tester);
      await pumpApp(tester);
      await searchFromHome(tester, 'su arıza');

      await tester.tap(
        find.descendant(
          of: find.byType(SearchResultTile),
          matching: find.text('Su Arıza'),
        ),
      );
      await tester.pumpAndSettle();
      expect(urls, ['tel:185']);
    });

    testWidgets('sonuç yoksa Beyaz Masa önerilir', (tester) async {
      await pumpApp(tester);
      await searchFromHome(tester, 'xyzqw');

      expect(find.text('"xyzqw" için sonuç bulunamadı.'), findsOneWidget);
      expect(find.text("Alo 153 Beyaz Masa'yı arayın"), findsOneWidget);
    });
  });
}
