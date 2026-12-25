import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/tenders/data/repositories/tender_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tek ilanı olan API; [status] verilirse detay isteği hata döner.
class _FakeApi extends ApiClient {
  _FakeApi({this.status}) : super(baseUrl: Uri.parse('http://api.test'));

  int? status;

  static const Map<String, dynamic> _item = {
    'id': 't1',
    'title': 'Kömür alımı',
    'summary': null,
    'number': 'E-1',
    'tenderAt': '2027-01-10T11:00:00Z',
    'officialUrl': 'https://www.agri.bel.tr/ihale/6/',
    'publishedAt': '2026-12-20T09:00:00Z',
  };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    if (path == '/api/tenders') return [_item];
    if (status != null) throw ApiException('x', statusCode: status);
    return _item;
  }
}

Future<void> openTender(WidgetTester tester, ApiClient api) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(tenderRepository: ApiTenderRepository(api)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('İhale İlanları'));
  await tester.pumpAndSettle();
  expect(find.text('İhale: 10 Ocak 2027 · 14:00'), findsOneWidget);
  await tester.tap(find.text('Kömür alımı'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('detayda ihale tarihi ve numarası görünür', (tester) async {
    await openTender(tester, _FakeApi());
    expect(find.text('10 Ocak 2027 · 14:00'), findsOneWidget);
    expect(find.text('E-1'), findsOneWidget);
  });

  testWidgets('yayından kalkan ilan açıkça belirtilir', (tester) async {
    await openTender(tester, _FakeApi(status: 404));
    expect(find.text('Bu ihale ilanı yayında değil.'), findsOneWidget);
  });

  testWidgets('sunucu hatasından sonra yeniden denenebilir', (tester) async {
    final _FakeApi api = _FakeApi(status: 500);
    await openTender(tester, api);
    expect(find.textContaining('İhale ilanı yüklenemedi.'), findsOneWidget);
    api.status = null;
    await tester.tap(find.textContaining('Tekrar').last);
    await tester.pumpAndSettle();
    expect(find.text('E-1'), findsOneWidget);
  });
}
