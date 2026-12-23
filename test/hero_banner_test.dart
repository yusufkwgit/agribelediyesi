import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/home/presentation/widgets/hero_banner.dart';
import 'package:agri_belediyesi/features/home/presentation/widgets/hero_slide.dart';
import 'package:agri_belediyesi/features/news/data/models/news_article.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:agri_belediyesi/core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingNewsRepository extends MockNewsRepository {
  @override
  Future<List<NewsArticle>> fetchAll() async => throw Exception('bağlantı yok');
}

/// Görseli olmayan ve görsel dosyası eksik olan iki haberle birlikte sınırı
/// aşan sayıda haber döndürür.
class _ManyNewsRepository extends MockNewsRepository {
  @override
  Future<List<NewsArticle>> fetchAll() async => [
        for (int i = 1; i <= 6; i++)
          NewsArticle(
            id: '$i',
            title: 'Uzun başlıklı deneme haberi numara $i ' * 3,
            category: NewsCategory.social,
            publishedAt: DateTime(2026, 12, 20 - i),
            imageAsset: i == 2 ? 'assets/images/yok.png' : null,
          ),
      ];
}

const String parkTitle = "Ağrı Belediyesi'nden Çifte Park Açılışı";

Future<void> pumpApp(
  WidgetTester tester, {
  NewsRepository repository = const MockNewsRepository(),
  Size size = const Size(360, 800),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(newsRepository: repository));
  await tester.pumpAndSettle();
}

/// Otomatik geçiş süresini doldurur ve animasyonu bitirir.
Future<void> waitForNext(WidgetTester tester) async {
  await tester.pump(HeroBanner.autoPlayInterval);
  await tester.pumpAndSettle();
}

/// Gösterge noktalarına göre aktif slayt.
int activeDot(WidgetTester tester, int count) => [
      for (int i = 0; i < count; i++)
        tester.getSize(find.byKey(ValueKey<String>('hero-dot-$i'))).width,
    ].indexWhere((width) => width > 10);

void main() {
  testWidgets('slaytlar sırayla ilerler ve başa döner', (tester) async {
    await pumpApp(tester);
    expect(find.text("Alo 153'ü Ara").hitTestable(), findsOneWidget);
    expect(activeDot(tester, 5), 0);
    final double height = tester.getSize(find.byType(HeroBanner)).height;

    await waitForNext(tester);
    expect(find.byType(MayorSlide), findsOneWidget);
    expect(find.text('Belediye Başkanı'), findsNothing);
    expect(find.text('Ağrı Belediye Eş Başkanı'), findsOneWidget);
    expect(find.text('Özgeçmişi Oku'), findsOneWidget);
    expect(find.text('Hazal Aras'), findsOneWidget);
    expect(activeDot(tester, 5), 1);
    expect(tester.getSize(find.byType(HeroBanner)).height, height);

    await waitForNext(tester);
    expect(find.text(parkTitle), findsOneWidget);
    // Haber slaytında kategori etiketi gösterilmez.
    expect(find.text('Park & Çevre'), findsNothing);
    expect(activeDot(tester, 5), 2);
    expect(tester.getSize(find.byType(HeroBanner)).height, height);

    await waitForNext(tester);
    await waitForNext(tester);
    expect(activeDot(tester, 5), 4);
    await waitForNext(tester);
    expect(activeDot(tester, 5), 0);
    expect(find.text('Talep Bildir').hitTestable(), findsOneWidget);
  });

  test('başkan fotoğrafı uygulama paketinde', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ByteData data = await rootBundle.load(AppAssets.mayorPhoto);
    expect(data.lengthInBytes, greaterThan(100000));
  });

  testWidgets('başkan slaytı özgeçmiş sayfasını açar', (tester) async {
    await pumpApp(tester);
    await waitForNext(tester);

    await tester.tap(find.text('Özgeçmişi Oku'));
    await tester.pumpAndSettle();
    expect(find.text('Özgeçmiş'), findsOneWidget);
    expect(find.textContaining("1975 yılında Ağrı'da"), findsOneWidget);
    expect(find.text('Ağrı Belediye Eş Başkanı'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.byType(MayorSlide), findsOneWidget);
  });

  testWidgets('parmak basılıyken durur, bırakınca devam eder', (tester) async {
    await pumpApp(tester);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(HeroBanner)),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump(HeroBanner.autoPlayInterval * 3);
    expect(activeDot(tester, 5), 0);

    await gesture.moveBy(const Offset(-220, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(activeDot(tester, 5), 1);

    await waitForNext(tester);
    expect(activeDot(tester, 5), 2);
  });

  testWidgets('kart ve buton haberi açar; sayfa arkadayken durur', (
    tester,
  ) async {
    await pumpApp(tester);
    await waitForNext(tester);
    await waitForNext(tester);

    for (final String target in [parkTitle, 'Haberi Oku']) {
      await tester.tap(find.text(target));
      await tester.pumpAndSettle();
      expect(find.text('Haber Detayı'), findsWidgets, reason: target);

      await tester.pump(HeroBanner.autoPlayInterval * 2);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(activeDot(tester, 5), 2, reason: target);
    }
  });

  testWidgets('haber alınamazsa Beyaz Masa ve Başkan slaytları kalır', (
    tester,
  ) async {
    await pumpApp(tester, repository: _FailingNewsRepository());
    expect(find.byKey(const ValueKey<String>('hero-dot-2')), findsNothing);

    await waitForNext(tester);
    expect(find.byType(MayorSlide), findsOneWidget);
    expect(activeDot(tester, 2), 1);

    await waitForNext(tester);
    expect(find.text('Talep Bildir').hitTestable(), findsOneWidget);
    expect(activeDot(tester, 2), 0);
  });

  testWidgets(
      'en çok 4 haber; görselsiz haber, dar ekran ve büyük yazı '
      'taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      repository: _ManyNewsRepository(),
      size: const Size(320, 900),
    );

    await waitForNext(tester);
    expect(find.byType(MayorSlide), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (int i = 2; i <= 5; i++) {
      await waitForNext(tester);
      expect(activeDot(tester, 6), i);
      expect(find.byType(NewsSlide), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await waitForNext(tester);
    expect(activeDot(tester, 6), 0);
  });
}
