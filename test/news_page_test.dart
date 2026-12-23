import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/news/data/models/news_article.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:agri_belediyesi/features/news/presentation/widgets/news_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const String parkTitle = "Ağrı Belediyesi'nden Çifte Park Açılışı";
const String waterTitle =
    "Fırat Mahallesi 927. Sokak'ta 200 Metrelik Hat Yenilendi";
const String gardenTitle = "Kadın Kent Bostanı'nda Sezonun Son Hasadı Yapıldı";

/// [isOffline] iken hata, sonra veri döndürür.
class _FlakyNewsRepository extends MockNewsRepository {
  bool isOffline = true;

  @override
  Future<List<NewsArticle>> fetchAll() async {
    if (isOffline) throw Exception('bağlantı yok');
    return super.fetchAll();
  }
}

Future<void> openNews(
  WidgetTester tester, {
  NewsRepository repository = const MockNewsRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(AgriBelediyesiApp(newsRepository: repository));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Haberler'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('manşet ve son haberler gösterilir, Şehir sekmesi seçili kalır', (
    tester,
  ) async {
    await openNews(tester);

    expect(find.text('Haberlerde ara...'), findsOneWidget);
    expect(find.text('Son Haberler'), findsOneWidget);
    expect(find.byType(NewsCard), findsNWidgets(3));
    expect(
      tester.widget<NewsCard>(find.byType(NewsCard).first).isFeatured,
      isTrue,
    );
    final NavigationBar bar = tester.widget(find.byType(NavigationBar));
    expect(bar.selectedIndex, 3);
  });

  testWidgets('kategori filtresi listeyi daraltır ve Tümü geri getirir', (
    tester,
  ) async {
    await openNews(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Altyapı'));
    await tester.pumpAndSettle();
    expect(find.text(waterTitle), findsOneWidget);
    expect(find.text(parkTitle), findsNothing);
    expect(find.text('Sonuçlar'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tümü'));
    await tester.pumpAndSettle();
    expect(find.byType(NewsCard), findsNWidgets(3));
  });

  testWidgets('arama Türkçe harflere duyarsızdır', (tester) async {
    await openNews(tester);

    for (final String query in ['FIRAT', 'firat', 'fırat ']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.text(waterTitle), findsOneWidget, reason: query);
      expect(find.byType(NewsCard), findsOneWidget, reason: query);
    }

    await tester.enterText(find.byType(TextField), 'olmayan');
    await tester.pumpAndSettle();
    expect(find.text('Aramanıza uygun haber bulunamadı.'), findsOneWidget);
  });

  testWidgets('detay açılır, geri ile listeye ve Şehir ekranına dönülür', (
    tester,
  ) async {
    await openNews(tester);

    await tester.tap(find.text(gardenTitle));
    await tester.pumpAndSettle();
    expect(find.text('Haber Detayı'), findsWidgets);
    expect(find.textContaining(gardenTitle), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Son Haberler'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('Etkinlikler'), findsOneWidget);
  });

  testWidgets('yükleme hatasında tekrar denenebilir', (tester) async {
    final _FlakyNewsRepository repository = _FlakyNewsRepository();
    await openNews(tester, repository: repository);

    repository.isOffline = false;
    await tester.tap(find.textContaining('Haberler yüklenemedi.'));
    await tester.pumpAndSettle();
    expect(find.byType(NewsCard), findsNWidgets(3));
  });
}
