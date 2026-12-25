import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/announcements/presentation/widgets/announcement_tile.dart';
import 'package:agri_belediyesi/features/events/presentation/widgets/event_tile.dart';
import 'package:agri_belediyesi/features/events/presentation/widgets/featured_event_card.dart';
import 'package:agri_belediyesi/shared/utils/calendar_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
}

Future<void> openModule(WidgetTester tester, String name) async {
  await pumpApp(tester);
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  group('Duyurular', () {
    testWidgets('dört duyuru özetleriyle listelenir', (tester) async {
      await openModule(tester, 'Duyurular');

      expect(find.text('Resmi İlan ve Bilgilendirmeler'), findsOneWidget);
      expect(find.byType(AnnouncementTile), findsNWidgets(4));
      expect(find.text('09 Aralık 2026'), findsOneWidget);
      expect(find.textContaining('açık teklif usulü'), findsOneWidget);
      expect(selectedTab(tester), 3);
    });

    testWidgets('İmar & İhale filtresi iki kategoriyi birlikte gösterir', (
      tester,
    ) async {
      await openModule(tester, 'Duyurular');

      final Finder chip = find.widgetWithText(ChoiceChip, 'İmar & İhale');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementTile), findsNWidgets(2));
      expect(find.text('İmar'), findsOneWidget);
      expect(find.text('İhale'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'KIRALAMA');
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementTile), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'olmayan');
      await tester.pumpAndSettle();
      expect(find.text('Aramanıza uygun duyuru bulunamadı.'), findsOneWidget);
    });

    testWidgets('ana sayfadan açılınca geri tuşu ana sayfaya döner', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.text('Arşiv'));
      await tester.pumpAndSettle();
      expect(find.text('Duyuru veya ilan ara...'), findsOneWidget);
      expect(selectedTab(tester), 0);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
    });
  });

  group('Etkinlikler', () {
    testWidgets('öne çıkan ve yaklaşan etkinlikler gösterilir', (
      tester,
    ) async {
      await openModule(tester, 'Etkinlikler');

      expect(find.byType(FeaturedEventCard), findsOneWidget);
      expect(find.text('19 Aralık 2026 · 14:00'), findsOneWidget);
      expect(find.text('Takvime Ekle'), findsOneWidget);
      expect(find.byType(EventTile), findsNWidgets(3));
      expect(find.text('ARA'), findsNWidgets(3));
      expect(find.text('10:30 · Belediye Meclis Salonu'), findsOneWidget);
      expect(selectedTab(tester), 3);
    });

    testWidgets('etkinlik detayı açılır ve geri dönülür', (tester) async {
      await openModule(tester, 'Etkinlikler');

      await tester.tap(find.text('Çocuklar İçin Kış Masalları Tiyatrosu'));
      await tester.pumpAndSettle();
      expect(find.text('Etkinlik Detayı'), findsWidgets);
      expect(find.text('24 Aralık 2026 · 13:00'), findsOneWidget);
      expect(find.text('Kültür ve Kongre Merkezi'), findsOneWidget);
      expect(find.text('Takvime Ekle'), findsOneWidget);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('Yaklaşan Etkinlikler'), findsOneWidget);
    });

    test('takvim bağlantısı Türkiye saatiyle oluşturulur', () {
      final Uri uri = CalendarLauncher.buildUri(
        title: 'Panel & Söyleşi',
        startsAt: DateTime(2026, 12, 19, 14),
        location: 'Kültür Merkezi',
      );

      expect(uri.queryParameters['text'], 'Panel & Söyleşi');
      expect(uri.queryParameters['dates'], '20261219T140000/20261219T150000');
      expect(uri.queryParameters['ctz'], 'Europe/Istanbul');

      final Uri withEnd = CalendarLauncher.buildUri(
        title: 'Panel',
        startsAt: DateTime(2026, 12, 19, 14),
        endsAt: DateTime(2026, 12, 20, 18),
        location: 'Kültür Merkezi',
      );
      expect(
        withEnd.queryParameters['dates'],
        '20261219T140000/20261220T180000',
      );
    });
  });
}
