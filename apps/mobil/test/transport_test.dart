import 'dart:convert';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/module_header.dart';
import 'package:agri_belediyesi/features/transport/data/models/transport_card.dart';
import 'package:agri_belediyesi/features/transport/data/repositories/transport_repository.dart';
import 'package:agri_belediyesi/features/transport/presentation/widgets/card_transaction_tile.dart';
import 'package:agri_belediyesi/features/transport/presentation/widgets/qr_preview.dart';
import 'package:agri_belediyesi/shared/utils/number_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  group('Gezinme', () {
    testWidgets('alt menüdeki buton QR kodu ve kart özetini açar',
        (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'QR Okut');

      expect(selectedTab(tester), 2);
      expect(find.byType(QrPreview), findsOneWidget);
      expect(find.text('Örnek/simülasyon verisidir'), findsOneWidget);
      expect(find.text('Ulaşım Kartım'), findsOneWidget);
      expect(find.text('186,50 TL'), findsOneWidget);
      expect(find.textContaining('arayüz prototipidir'), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 0);
    });

    testWidgets('Profil, QR ekranını prototip olarak açar', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'Profil');
      expect(find.text('Prototip, örnek veriyle çalışır'), findsOneWidget);
      await tapText(tester, 'QR ve Ulaşım Kartım');

      expect(selectedTab(tester), 2);
      expect(find.byType(QrPreview), findsOneWidget);
    });

    testWidgets('QR ekranından otobüs hatlarına geçilip geri dönülür', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapText(tester, 'QR Okut');
      await tapText(tester, 'Otobüs Hatları');
      expect(find.text('Hatlar & Seferler'), findsOneWidget);
      expect(selectedTab(tester), 2);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(QrPreview), findsOneWidget);
    });

    testWidgets('ana sayfadaki otobüs ve ihale kartları modülleri açar', (
      tester,
    ) async {
      await pumpApp(tester);
      for (final String title in ['Otobüs Hatları', 'İhale İlanları']) {
        await tapText(tester, title);
        expect(find.byType(ModuleHeader), findsOneWidget, reason: title);
        expect(find.text(title), findsOneWidget);

        await tester.tap(find.byTooltip('Geri'));
        await tester.pumpAndSettle();
        expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
      }
    });
  });

  testWidgets('QR kod 360x640 ekranda kaydırmadan görünür', (tester) async {
    await pumpApp(tester);
    tester.view.physicalSize = const Size(1080, 1920);
    await tester.pumpAndSettle();
    await tapText(tester, 'QR Okut');

    final double qrBottom = tester.getBottomLeft(find.byType(QrPreview)).dy;
    expect(
        qrBottom, lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy));
  });

  testWidgets('kart sorgusu bakiye ve hareketleri gösterir', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Otobüs Hatları');
    await tapText(tester, 'Bakiye');
    expect(find.byType(QrPreview), findsNothing);
    expect(find.text('Örnek/simülasyon verisidir'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123');
    await tapText(tester, 'Sorgula');
    expect(find.text('Kart numarası 12 haneli olmalıdır.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0400 1234 5678');
    await tapText(tester, 'Sorgula');
    expect(find.text('186,50 TL'), findsOneWidget);
    expect(find.byType(CardTransactionTile), findsNWidgets(4));
    expect(find.text('+200,00 TL'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '999999999999');
    await tapText(tester, 'Sorgula');
    expect(find.text('Bu numaraya ait kart bulunamadı.'), findsOneWidget);
    expect(find.byType(CardTransactionTile), findsNothing);
  });

  test('kart JSON dönüşümünde bilgi kaybetmez', () async {
    const TransportRepository repository = MockTransportRepository();
    Map<String, dynamic> roundTrip(Map<String, dynamic> json) =>
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

    final TransportCard? card = await repository.fetchCard(
      MockTransportRepository.sampleCardNumber,
    );
    final Map<String, dynamic> json = roundTrip(card!.toJson());
    expect(TransportCard.fromJson(json).toJson(), json);
  });

  test('tutar ve kart numarası biçimlendirilir', () {
    expect(NumberFormatter.lira(123405), '1.234,05 TL');
    expect(TransportCard.formatNumber('040012345678'), '0400 1234 5678');
  });
}
