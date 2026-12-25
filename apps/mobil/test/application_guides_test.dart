import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/application_guides/data/repositories/application_guide_repository.dart';
import 'package:agri_belediyesi/features/application_guides/presentation/providers/application_guides_provider.dart';
import 'package:agri_belediyesi/features/home/presentation/widgets/e_services_section.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tek rehberi olan API; [error] verilirse istekler onunla başarısız olur.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  ApiException? error;
  bool isEmpty = false;

  static const Map<String, dynamic> _guide = {
    'id': 'r1',
    'title': 'Su Abonelik',
    'summary': null,
    'phone': null,
    'onlineUrl': null,
    'updatedAt': '2026-12-24T10:00:00Z',
    'sections': [
      {'title': 'Belgeler', 'body': '- Tapu'},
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
    if (path == '/api/application-guides') {
      return isEmpty ? <dynamic>[] : [_guide];
    }
    return path == '/api/application-guides/r1'
        ? _guide
        : throw const ApiException('x', statusCode: 404);
  }
}

/// Banner'a sığmayacak kadar haber.
class _ManyNews extends MockNewsRepository {
  const _ManyNews();

  @override
  Future<List<NewsArticle>> fetchAll() async => [
        for (int i = 1; i <= 8; i++)
          NewsArticle(
            id: '$i',
            title: 'Haber $i',
            category: NewsCategory.values.first,
            publishedAt: DateTime(2026, 12, 20 - i),
          ),
      ];
}

Future<void> pumpHome(
  WidgetTester tester, {
  ApplicationGuideRepository repository =
      const MockApplicationGuideRepository(),
  NewsRepository news = const MockNewsRepository(),
  Size size = const Size(360, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      applicationGuideRepository: repository,
      newsRepository: news,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  group('Ana sayfa ızgarası', () {
    testWidgets('üçerli iki sıradır', (tester) async {
      await pumpHome(tester);
      final List<Rect> cards = [
        for (final Element card in find.byType(ServiceCard).evaluate())
          tester.getRect(find.byWidget(card.widget)),
      ];
      expect(cards, hasLength(6));
      expect({for (final Rect card in cards.take(3)) card.top}, hasLength(1));
      expect({for (final Rect card in cards.skip(3)) card.top}, hasLength(1));
      expect(cards[3].top, greaterThan(cards[0].bottom));
      expect(cards[3].left, cards[0].left);
      expect(cards[5].left, cards[2].left);
      expect(
        {for (final Rect card in cards) card.width.round()},
        hasLength(1),
      );
    });

    testWidgets('dar ekranda ve büyük yazıda taşmaz', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpHome(tester, size: const Size(320, 1800));
      expect(tester.takeException(), isNull);
      expect(find.byType(ServiceCard), findsNWidgets(6));
    });

    testWidgets('Haberler kartı banner dışındaki haberleri de açar', (
      tester,
    ) async {
      await pumpHome(
        tester,
        news: const _ManyNews(),
        size: const Size(360, 4000),
      );
      expect(find.text('Haber 8'), findsNothing);
      await tapText(tester, 'Haberler');
      for (int i = 1; i <= 8; i++) {
        expect(find.text('Haber $i').hitTestable(), findsOneWidget);
      }
    });
  });

  testWidgets('ana sayfadan rehber açılır, belgeler maddelenir', (
    tester,
  ) async {
    await pumpHome(tester);
    await tapText(tester, 'Başvuru Rehberi');
    expect(find.text('Başvuru ve gerekli belgeler'), findsOneWidget);
    await tapText(tester, 'Nikah İşlemleri');

    expect(find.text('Biyometrik fotoğraf'), findsNothing);
    await tapText(tester, 'Gerekli belgeler');
    expect(find.text('Biyometrik fotoğraf'), findsOneWidget);
    expect(find.text('Aslıyla birlikte getirin:'), findsOneWidget);
    expect(find.text('•'), findsNWidgets(2));
    expect(find.text('Evlendirme birimine.'), findsNothing);

    expect(find.text('Online İşlem Sayfası'), findsOneWidget);
    expect(find.text('Birimi Ara · 0472 000 00 01'), findsOneWidget);
    expect(find.textContaining('20 Aralık 2026'), findsOneWidget);
  });

  testWidgets('tek başlık açık gelir, telefon yoksa santral gösterilir', (
    tester,
  ) async {
    await pumpHome(tester);
    await tapText(tester, 'Başvuru Rehberi');
    await tapText(tester, 'Defin İşlemleri');
    expect(find.text('Hekim düzenler.'), findsOneWidget);
    expect(find.text('Santrali Ara · 0472 215 11 90'), findsOneWidget);
    expect(find.text('Online İşlem Sayfası'), findsNothing);
  });

  testWidgets('aramadan rehbere gidilir', (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'gömme izin');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tapText(tester, 'Defin İşlemleri');
    expect(find.text('Hekim düzenler.'), findsOneWidget);
  });

  testWidgets('API hatası listede ve detayda yeniden denenir', (tester) async {
    final _FakeApi api = _FakeApi()..error = const ApiException('x');
    await pumpHome(tester, repository: ApiApplicationGuideRepository(api));
    await tapText(tester, 'Başvuru Rehberi');
    final Finder listError = find.textContaining('rehberi yüklenemedi.');
    expect(listError, findsOneWidget);
    api.error = null;
    await tester.tap(listError);
    await tester.pumpAndSettle();

    api.error = const ApiException('x', statusCode: 500);
    await tapText(tester, 'Su Abonelik');
    final Finder detailError = find.textContaining('Rehber yüklenemedi.');
    expect(detailError, findsOneWidget);
    api.error = null;
    await tester.tap(detailError);
    await tester.pumpAndSettle();
    expect(find.text('Tapu'), findsOneWidget);
  });

  testWidgets('hiç rehber yoksa açıkça belirtilir', (tester) async {
    await pumpHome(
      tester,
      repository: ApiApplicationGuideRepository(_FakeApi()..isEmpty = true),
    );
    await tapText(tester, 'Başvuru Rehberi');
    expect(find.text('Başvuru rehberi henüz eklenmedi.'), findsOneWidget);
  });

  test('yayından kalkan rehber bağlantı hatasından ayrılır', () async {
    final ApplicationGuideProvider provider = ApplicationGuideProvider(
      repository: ApiApplicationGuideRepository(_FakeApi()),
      guideId: 'silinmis',
    );
    await provider.load();
    expect(provider.errorMessage, 'Bu rehber artık yayında değil.');
  });
}
