import 'dart:convert';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/module_header.dart';
import 'package:agri_belediyesi/core/widgets/navigation_tile.dart';
import 'package:agri_belediyesi/features/transport/data/models/bus_line.dart';
import 'package:agri_belediyesi/features/transport/data/models/transport_card.dart';
import 'package:agri_belediyesi/features/transport/data/repositories/transport_repository.dart';
import 'package:agri_belediyesi/features/transport/presentation/widgets/card_transaction_tile.dart';
import 'package:agri_belediyesi/features/transport/presentation/widgets/qr_preview.dart';
import 'package:agri_belediyesi/shared/utils/number_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// İlk istekte hata, sonrakilerde veri döndürür.
class _FlakyTransportRepository extends MockTransportRepository {
  bool _failed = false;

  @override
  Future<List<BusLine>> fetchLines() async {
    if (!_failed) {
      _failed = true;
      throw Exception('bağlantı yok');
    }
    return super.fetchLines();
  }
}

Future<void> pumpApp(
  WidgetTester tester, {
  TransportRepository repository = const MockTransportRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(transportRepository: repository));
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

    testWidgets('QR ekranından otobüs hatlarına geçilip geri dönülür', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapText(tester, 'QR Okut');
      await tapText(tester, 'Otobüs Hatları');
      expect(find.text('Hatlar & Güzergah'), findsOneWidget);
      expect(selectedTab(tester), 2);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(QrPreview), findsOneWidget);
    });

    testWidgets('ana sayfadaki otobüs ve ihale kartları modülleri açar', (
      tester,
    ) async {
      await pumpApp(tester);
      for (final String title in ['Otobüs Güzergahları', 'İhale İlanları']) {
        await tapText(tester, title);
        expect(find.byType(ModuleHeader), findsOneWidget, reason: title);
        expect(find.text(title), findsOneWidget);

        await tester.tap(find.byTooltip('Geri'));
        await tester.pumpAndSettle();
        expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
      }
    });
  });

  group('Hatlar & Güzergah', () {
    testWidgets('arama Türkçe büyük/küçük harfe duyarsızdır', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'Otobüs Güzergahları');

      for (final String query in ['ÜNİVERSİTE', 'üniversite']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump();
        expect(find.byType(NavigationTile), findsOneWidget, reason: query);
        expect(find.text('Merkez - Üniversite'), findsOneWidget);
      }

      // Durak adıyla arama
      await tester.enterText(find.byType(TextField), 'SANAYİ kavşağı');
      await tester.pump();
      expect(find.text('Merkez - Otogar'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'olmayan hat');
      await tester.pump();
      expect(find.text('Aramanızla eşleşen hat bulunamadı.'), findsOneWidget);
    });

    testWidgets('hatta dokununca duraklar sırayla gösterilir', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'Otobüs Güzergahları');
      await tapText(tester, 'Merkez - Otogar');

      double previous = 0;
      for (final String stop in [
        'Kent Meydanı',
        'Cumhuriyet Caddesi',
        'Belediye',
        'Sanayi Kavşağı',
        'Otogar',
      ]) {
        final double top = tester.getTopLeft(find.text(stop)).dy;
        expect(top, greaterThan(previous), reason: stop);
        previous = top;
      }

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationTile), findsNWidgets(5));
    });

    testWidgets('yükleme hatasında tekrar denenir', (tester) async {
      await pumpApp(tester, repository: _FlakyTransportRepository());
      await tapText(tester, 'Otobüs Güzergahları');

      await tester.tap(find.textContaining('Otobüs hatları yüklenemedi.'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationTile), findsNWidgets(5));
    });
  });

  testWidgets('sefer saatleri hat ve güne göre değişir', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Otobüs Güzergahları');
    await tapText(tester, 'Sefer Saatleri');
    expect(find.text('06:30'), findsOneWidget);
    expect(find.text('06:50'), findsOneWidget);

    await tapText(tester, 'Hafta Sonu');
    expect(find.text('06:30'), findsNothing);
    expect(find.text('07:00'), findsOneWidget);

    final Finder airport = find.text('A5 Merkez - Havalimanı');
    await tester.ensureVisible(airport);
    await tester.pumpAndSettle();
    await tester.tap(airport);
    await tester.pumpAndSettle();
    expect(find.text('4 sefer'), findsOneWidget);
    expect(find.text('18:30'), findsOneWidget);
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
    await tapText(tester, 'Otobüs Güzergahları');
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

  test('modeller JSON dönüşümünde bilgi kaybetmez', () async {
    const TransportRepository repository = MockTransportRepository();
    Map<String, dynamic> roundTrip(Map<String, dynamic> json) =>
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

    for (final BusLine line in await repository.fetchLines()) {
      final Map<String, dynamic> json = roundTrip(line.toJson());
      expect(BusLine.fromJson(json).toJson(), json);
    }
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
