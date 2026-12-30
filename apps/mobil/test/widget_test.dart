import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/module_header.dart';
import 'package:agri_belediyesi/features/announcements/data/repositories/announcement_repository.dart';
import 'package:agri_belediyesi/features/home/presentation/providers/home_provider.dart';
import 'package:agri_belediyesi/features/news/data/repositories/news_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpApp(WidgetTester tester) async {
  // Tipik bir Android telefon ekranı (360x800 dp).
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  // Önbellekteki Future, önceki testin sahte zaman bölgesine bağlı kalır.
  setUp(rootBundle.clear);

  group('Ana sayfa', () {
    testWidgets('tasarımdaki bölümleri gösterir', (tester) async {
      await pumpApp(tester);

      expect(find.text('Ağrı Belediyesi'), findsOneWidget);
      expect(find.text('Vatandaş Hizmet Portalı'), findsOneWidget);
      expect(find.text('Hizmet, fatura veya duyuru ara...'), findsOneWidget);
      expect(find.text('Ağrı İçin Kesintisiz Hizmet').hitTestable(),
          findsOneWidget);
      expect(find.text('Mahallem').hitTestable(), findsOneWidget);
      await scrollTo(tester, find.text('İhale İlanları'));
      expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
      expect(find.text('E-Belediye'), findsOneWidget);
      expect(find.text('Su Faturası'), findsNothing);
      expect(find.text('Otobüs Hatları'), findsOneWidget);
      expect(find.text('İhale İlanları'), findsOneWidget);
      expect(find.text('Vefat İlanları'), findsNothing);
      expect(find.text('Emlak Vergisi'), findsNothing);

      await scrollTo(tester, find.text('Güncel Duyurular'));
      expect(
        find.text('Kazım Karabekir Mahallesi 400m İçme Suyu Hattı Yenilendi'),
        findsOneWidget,
      );
      expect(find.text('17 Aralık 2026'), findsOneWidget);

      await scrollTo(tester, find.text('Belediye Santral & Su Arıza'));
      expect(find.text('0472 215 11 90 · Alo 185'), findsOneWidget);

      // Bildirim rozeti
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('alt menüde beş sekme vardır', (tester) async {
      await pumpApp(tester);

      final Finder nav = find.byType(NavigationBar);
      for (final String label in [
        'Ana Sayfa',
        'Beyaz Masa',
        'QR Okut',
        'Şehir',
        'Profil',
      ]) {
        expect(
          find.descendant(of: nav, matching: find.text(label)),
          findsOneWidget,
        );
      }
    });
  });

  group('Gezinme', () {
    testWidgets('hizmet kartı ilgili sayfayı açar ve geri dönülür', (
      tester,
    ) async {
      await pumpApp(tester);

      await scrollTo(tester, find.text('Nöbetçi Eczane'));
      await tester.tap(find.text('Nöbetçi Eczane'));
      await tester.pumpAndSettle();
      expect(find.text('Nöbetçi Eczaneler'), findsWidgets);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
    });

    testWidgets('duyuruya dokununca detay sayfası açılır', (tester) async {
      await pumpApp(tester);

      final Finder title = find.text(
        'Emlak ve Çevre Temizlik Vergisi 2. Taksit Son Ödeme Tarihi',
      );
      await scrollTo(tester, title);
      await tester.tap(title);
      await tester.pumpAndSettle();

      expect(find.text('Duyuru Detayı'), findsWidgets);
      expect(find.textContaining('2. Taksit Son Ödeme'), findsOneWidget);
    });

    testWidgets('Şehir sekmesinden modül sayfalarına geçilir', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Şehir'));
      await tester.pumpAndSettle();

      for (final String module in [
        'Mahallem',
        'Haberler',
        'Duyurular',
        'Etkinlikler',
        'Vefat İlanları',
        'Nöbetçi Eczaneler',
        'Önemli Telefonlar',
      ]) {
        await tester.ensureVisible(find.text(module));
        await tester.pumpAndSettle();
        await tester.tap(find.text(module));
        await tester.pumpAndSettle();
        expect(find.byType(ModuleHeader), findsOneWidget, reason: module);
        final NavigationBar bar = tester.widget(find.byType(NavigationBar));
        expect(bar.selectedIndex, 3, reason: module);

        await tester.tap(find.byTooltip('Geri'));
        await tester.pumpAndSettle();
        expect(find.byType(ModuleHeader), findsNothing, reason: module);
      }
    });

    testWidgets('arama sorgusu arama sayfasına iletilir', (tester) async {
      await pumpApp(tester);

      await tester.enterText(find.byType(TextField), 'su arızası');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Arama'), findsWidgets);
      expect(find.textContaining('"su arızası"'), findsOneWidget);
    });

    testWidgets('Talep Bildir, Beyaz Masa sekmesini açar', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Talep Bildir').hitTestable());
      await tester.pumpAndSettle();

      final NavigationBar bar = tester.widget(find.byType(NavigationBar));
      expect(bar.selectedIndex, 1);
    });
  });

  group('HomeProvider', () {
    test('duyuruları sahte veri kaynağından yükler', () async {
      final HomeProvider provider = HomeProvider(
        announcementRepository: const MockAnnouncementRepository(),
        newsRepository: const MockNewsRepository(),
      );

      expect(provider.announcements, isEmpty);
      await provider.loadAnnouncements();

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.announcements, hasLength(2));
      expect(provider.eServices, hasLength(6));
    });
  });
}
