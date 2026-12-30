import 'dart:io';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/localization/app_language.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_place.dart';
import 'package:agri_belediyesi/features/city_guide/data/repositories/city_guide_repository.dart';
import 'package:agri_belediyesi/features/neighborhood/data/neighborhood_repository.dart';
import 'package:agri_belediyesi/features/neighborhood/presentation/my_neighborhood_card.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yanıtı testte değiştirilebilen veri kaynağı.
class _FakeRepository implements NeighborhoodRepository {
  CityStatus status = (roads: const [], notices: const []);
  bool isOffline = false;
  int requests = 0;

  @override
  Future<CityStatus> fetchStatus() async {
    requests++;
    if (isOffline) throw const ApiException('Bağlantı yok.');
    return status;
  }
}

/// Uygulamanın tanımadığı durum ve tür de döndüren API.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    expect(path, '/api/neighborhoods/status');
    // Seçilen mahalle sunucuya bildirilmez.
    expect(query, isNull);
    return {
      'roads': [
        for (final String state in ['closed', 'yeniDurum'])
          {
            'neighborhood': 'Fatih Mahallesi',
            'state': state,
            'note': null,
            'updatedAt': '2026-12-30T06:05:00Z',
            'validUntil': '2026-12-30T18:05:00Z',
          },
      ],
      'notices': [
        {
          'id': '1',
          'kind': 'yeniTur',
          'message': 'Bilgi',
          'isCityWide': false,
          'neighborhoods': ['Gazi Mahallesi'],
          'startsAt': '2026-12-30T06:05:00Z',
          'endsAt': '2026-12-30T08:05:00Z',
          'visibleUntil': '2026-12-30T08:05:00Z',
          'updatedAt': '2026-12-30T06:05:00Z',
        },
      ],
    };
  }
}

RoadStatus _road(
  String name,
  RoadState state, {
  Duration left = const Duration(hours: 2),
}) =>
    RoadStatus(
      neighborhood: name,
      state: state,
      updatedAt: DateTime.utc(2026, 12, 30, 9, 5),
      validUntil: TurkeyTime.now().add(left),
    );

NeighborhoodNotice _waterCut(Duration start, Duration end) {
  final DateTime now = TurkeyTime.now();
  return NeighborhoodNotice(
    id: '1',
    kind: NoticeKind.waterCut,
    message: 'Ana hat arızası',
    isCityWide: true,
    neighborhoods: const [],
    startsAt: now.add(start),
    endsAt: now.add(end),
    visibleUntil: now.add(end + const Duration(hours: 6)),
    updatedAt: now,
  );
}

Future<void> _pumpApp(
  WidgetTester tester, {
  NeighborhoodRepository repository = const MockNeighborhoodRepository(),
  AppLanguage language = AppLanguage.turkish,
  Size size = const Size(1080, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      neighborhoodRepository: repository,
      initialLanguage: language,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapCard(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byType(MyNeighborhoodCard),
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const PageStorageKey<String>('home-list')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byType(MyNeighborhoodCard));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Önbellekteki Future, önceki testin sahte zaman bölgesine bağlı kalır.
    rootBundle.clear();
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('mahalle adları API’deki listeyle aynıdır', () async {
    final String source = File(
      '../../backend/AgriBelediyesi.Api/Data/Neighborhood.cs',
    ).readAsStringSync();
    expect(
      [
        for (final CityPlace place
            in (await const AssetCityGuideRepository().fetchGuide()).places)
          place.name,
      ],
      [
        for (final Match match
            in RegExp('"([^"]+ Mahallesi)"').allMatches(source))
          match[1],
      ],
    );
  });

  test('durum API’den okunur, bilinmeyen değer hata vermez', () async {
    final CityStatus status =
        await ApiNeighborhoodRepository(_FakeApi()).fetchStatus();
    expect(status.roads.first.state, RoadState.closed);
    expect(status.roads.first.updatedAt.hour, 9);
    expect(status.roads.last.state, isNull);
    expect(status.notices.single.kind, isNull);
    expect(status.notices.single.covers('Gazi Mahallesi'), isTrue);
    expect(status.notices.single.covers('Fatih Mahallesi'), isFalse);
  });

  testWidgets('mahalle seçilir, durumu görünür ve seçim saklanır', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tapCard(tester);
    await tester.scrollUntilVisible(find.text('Fatih Mahallesi'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Fatih Mahallesi'));
    await tester.pumpAndSettle();
    expect(find.text('Ekip çalışıyor'), findsOneWidget);
    expect(find.text('Ana cadde temizleniyor.'), findsOneWidget);
    expect(find.textContaining('Tahmini bitiş: '), findsOneWidget);
    expect(find.textContaining('sayacınızı koruyun'), findsOneWidget);
    expect(find.textContaining('Son güncelleme: '), findsNWidgets(3));

    // Başka mahallenin kesintisi görünmez, şehir geneli uyarı görünür.
    await tester.tap(find.text('Mahalleyi değiştir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abide Mahallesi'));
    await tester.pumpAndSettle();
    expect(find.text('Güncel yol bilgisi girilmemiş.'), findsOneWidget);
    expect(find.text('Su kesintisi'), findsNothing);
    expect(find.text('Kış uyarısı'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('my_neighborhood'),
      'Abide Mahallesi',
    );
  });

  testWidgets('mahalle seçilmeden istek gönderilmez, öne gelince yenilenir', (
    tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await _pumpApp(tester, repository: repository);
    expect(repository.requests, 0);

    SharedPreferences.setMockInitialValues({
      'my_neighborhood': 'Gazi Mahallesi',
    });
    await tester.pumpWidget(const SizedBox());
    await _pumpApp(tester, repository: repository);
    await tester.scrollUntilVisible(find.text('Gazi Mahallesi'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Girilmiş kesinti veya uyarı yok.'), findsOneWidget);

    repository.status = (
      roads: [
        _road('Gazi Mahallesi', RoadState.closed),
        _road('Fatih Mahallesi', RoadState.open),
      ],
      notices: [
        _waterCut(const Duration(hours: -3), const Duration(hours: -1))
      ],
    );
    for (final AppLifecycleState state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Yol kapalı'), findsOneWidget);
    expect(find.text('Yol açık'), findsNothing);
    expect(
      find.text('Son güncelleme: 30 Aralık 2026 · 09:05'),
      findsOneWidget,
    );
    expect(find.textContaining('sürüyor olabilir'), findsOneWidget);
  });

  testWidgets('süresi dolan durum gösterilmez, hata tekrar denenir', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'my_neighborhood': 'Gazi Mahallesi',
    });
    final _FakeRepository repository = _FakeRepository()..isOffline = true;
    await _pumpApp(tester, repository: repository);
    await _tapCard(tester);
    expect(find.textContaining('Mahalle durumu yüklenemedi.'), findsOneWidget);

    repository
      ..isOffline = false
      ..status = (
        roads: [
          _road(
            'Gazi Mahallesi',
            RoadState.open,
            left: const Duration(minutes: -1),
          ),
        ],
        notices: [
          _waterCut(const Duration(hours: 2), const Duration(hours: 4))
        ],
      );
    await tester.tap(find.textContaining('Mahalle durumu yüklenemedi.'));
    await tester.pumpAndSettle();
    expect(find.text('Güncel yol bilgisi girilmemiş.'), findsOneWidget);
    expect(find.textContaining('Başlangıç: '), findsOneWidget);
  });

  testWidgets('Kürtçe, dar ekranda taşmaz', (tester) async {
    SharedPreferences.setMockInitialValues({
      'my_neighborhood': 'Fatih Mahallesi',
    });
    await _pumpApp(
      tester,
      language: AppLanguage.kurmanji,
      size: const Size(960, 1700),
    );
    await _tapCard(tester);
    expect(find.text('Taxa Min'), findsOneWidget);
    expect(find.text('Ekîp dixebite'), findsOneWidget);
  });
}
