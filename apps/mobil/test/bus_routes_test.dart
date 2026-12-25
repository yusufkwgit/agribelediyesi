import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/navigation_tile.dart';
import 'package:agri_belediyesi/features/transport/data/repositories/bus_route_repository.dart';
import 'package:agri_belediyesi/features/transport/presentation/providers/bus_line_provider.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tek hattı olan API; [error] verilirse bütün istekler onunla başarısız olur.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  ApiException? error;
  bool isEmpty = false;

  static final Map<String, dynamic> _route = {
    'id': 'h1',
    'code': '7',
    'name': 'Üniversite',
    'startPoint': 'Valilik',
    'endPoint': 'Kampüs',
    'description': null,
    'stopNames': ['Kız Yurdu'],
    'stops': [
      {
        'name': 'Kız Yurdu',
        'direction': 'donus',
        'latitude': null,
        'longitude': null,
      },
    ],
    'schedules': [
      for (final String day in ['haftaIci', 'cumartesi', 'pazar'])
        {
          'direction': 'donus',
          'dayType': day,
          'departures': ['21:45:00'],
        },
    ],
  };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    if (error != null) throw error!;
    if (path == '/api/bus-routes') return isEmpty ? <dynamic>[] : [_route];
    return path == '/api/bus-routes/h1'
        ? _route
        : throw const ApiException('x', statusCode: 404);
  }
}

Future<void> openRoutes(
  WidgetTester tester, {
  BusRouteRepository repository = const MockBusRouteRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(busRouteRepository: repository));
  await tester.pumpAndSettle();
  await tapText(tester, 'Otobüs Güzergahları');
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('arama numara, ad ve durakta; harf büyüklüğü fark etmez', (
    tester,
  ) async {
    await openRoutes(tester);
    expect(find.byType(NavigationTile), findsNWidgets(2));
    for (final (String query, String result) in [
      ('HAVALİMANI', 'A5 · Merkez - Havalimanı'),
      ('a5', 'A5 · Merkez - Havalimanı'),
      ('SANAYİ kavşağı', 'A1 · Merkez - Otogar'),
    ]) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump();
      expect(find.byType(NavigationTile), findsOneWidget, reason: query);
      expect(find.text(result), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'olmayan hat');
    await tester.pump();
    expect(find.text('Aramanızla eşleşen hat bulunamadı.'), findsOneWidget);
  });

  testWidgets('detayda saatler yön ve güne göre değişir', (tester) async {
    await openRoutes(tester);
    await tapText(tester, 'A1 · Merkez - Otogar');
    expect(find.textContaining('Resmî tatillerde'), findsOneWidget);
    expect(find.text('Kent Meydanı → Otogar'), findsOneWidget);

    await tapText(tester, 'Hafta İçi');
    expect(find.text('06:50'), findsOneWidget);
    await tapText(tester, 'Cumartesi');
    expect(find.text('06:50'), findsNothing);
    expect(find.text('07:00'), findsOneWidget);
    await tapText(tester, 'Pazar');
    expect(find.text('Pazar için sefer bilgisi yok.'), findsOneWidget);

    double previous = 0;
    for (final String stop in ['Kent Meydanı', 'Sanayi Kavşağı', 'Otogar']) {
      final double top = tester.getTopLeft(find.text(stop)).dy;
      expect(top, greaterThan(previous), reason: stop);
      previous = top;
    }
    // Yalnızca konumu girilmiş durakta yol tarifi vardır.
    expect(find.byTooltip('Yol tarifi'), findsOneWidget);

    await tapText(tester, 'Dönüş');
    await tapText(tester, 'Hafta İçi');
    expect(find.text('Otogar → Kent Meydanı'), findsOneWidget);
    expect(find.text('07:10'), findsOneWidget);
    expect(find.text('Sanayi Kavşağı'), findsNothing);
  });

  testWidgets('durağı ve seferi girilmemiş hat açılır', (tester) async {
    await openRoutes(tester);
    await tapText(tester, 'A5 · Merkez - Havalimanı');
    expect(find.text('Durak bilgisi henüz eklenmedi.'), findsOneWidget);
    expect(find.textContaining('için sefer bilgisi yok.'), findsOneWidget);
    expect(find.text('Dönüş'), findsNothing);
  });

  testWidgets('API hatası listede ve detayda yeniden denenir', (tester) async {
    final _FakeApi api = _FakeApi()..error = const ApiException('x');
    await openRoutes(tester, repository: ApiBusRouteRepository(api));
    final Finder listError = find.textContaining('Otobüs hatları yüklenemedi.');
    expect(listError, findsOneWidget);
    api.error = null;
    await tester.tap(listError);
    await tester.pumpAndSettle();
    expect(find.text('Valilik – Kampüs'), findsOneWidget);

    api.error = const ApiException('x', statusCode: 500);
    await tapText(tester, '7 · Üniversite');
    final Finder detailError = find.textContaining('Hat bilgisi yüklenemedi.');
    expect(detailError, findsOneWidget);
    api.error = null;
    await tester.tap(detailError);
    await tester.pumpAndSettle();
    // Yalnızca dönüşü girilmiş hatta dönüş gösterilir.
    expect(find.text('Kampüs → Valilik'), findsOneWidget);
    expect(find.text('21:45'), findsOneWidget);
    expect(find.text('Kız Yurdu'), findsOneWidget);
  });

  testWidgets('hiç hat yoksa açıkça belirtilir', (tester) async {
    await openRoutes(
      tester,
      repository: ApiBusRouteRepository(_FakeApi()..isEmpty = true),
    );
    expect(find.text('Hat bilgisi henüz eklenmedi.'), findsOneWidget);
  });

  test('yayından kalkan hat bağlantı hatasından ayrılır', () async {
    final BusLineProvider provider = BusLineProvider(
      busRouteRepository: ApiBusRouteRepository(_FakeApi()),
      lineId: 'silinmis',
    );
    await provider.load();
    expect(provider.errorMessage, 'Bu hat artık yayında değil.');
  });
}
