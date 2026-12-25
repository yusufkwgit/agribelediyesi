import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

/// Tek haberi olan API; [status] verilirse detay isteği hata döner.
class _FakeApi extends ApiClient {
  _FakeApi({this.status}) : super(baseUrl: Uri.parse('http://api.test'));

  final int? status;

  static const Map<String, dynamic> _item = {
    'id': 'n1',
    'title': 'Yeni park açıldı',
    'summary': 'Kısa özet',
    'content': 'Uzun metin',
    'category': 'parks',
    'imageUrl': '/uploads/a.jpg',
    'publishedAt': '2026-12-17T09:30:00Z',
  };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    if (path == '/api/news') return [_item];
    if (status != null) throw ApiException('x', statusCode: status);
    return _item;
  }
}

/// Test ortamında her ağ isteği 400 döner. Yalnızca görselin açılamaması yok
/// sayılır; diğer hatalar testi düşürür.
Future<void> ignoringImageErrors(Future<void> Function() body) async {
  final FlutterExceptionHandler? original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is! NetworkImageLoadException) original?.call(details);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = original;
  }
}

Future<void> openArticle(WidgetTester tester, ApiClient api) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(newsRepository: ApiNewsRepository(api)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Haberler'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Yeni park açıldı').hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('haber detayında tam metin görünür', (tester) async {
    await ignoringImageErrors(() => openArticle(tester, _FakeApi()));
    expect(find.text('Uzun metin'), findsOneWidget);
  });

  testWidgets('yayından kalkan haber açıkça belirtilir', (tester) async {
    await ignoringImageErrors(
      () => openArticle(tester, _FakeApi(status: 404)),
    );
    expect(find.text('Bu haber yayında değil.'), findsOneWidget);
  });
}
