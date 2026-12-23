import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/module_header.dart';
import 'package:agri_belediyesi/features/home/presentation/widgets/statistics_section.dart';
import 'package:agri_belediyesi/features/tenders/data/models/tender.dart';
import 'package:agri_belediyesi/features/tenders/data/repositories/tender_repository.dart';
import 'package:agri_belediyesi/features/tenders/presentation/widgets/tender_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingTenderRepository extends MockTenderRepository {
  @override
  Future<List<Tender>> fetchAll() => Future.error(Exception('bağlantı yok'));
}

Future<void> pumpApp(
  WidgetTester tester, {
  TenderRepository tenders = const MockTenderRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(tenderRepository: tenders));
  await tester.pumpAndSettle();
}

Future<void> openTenders(WidgetTester tester) async {
  await tester.tap(find.text('İhale İlanları'));
  await tester.pumpAndSettle();
}

List<String> captureLaunches(WidgetTester tester) {
  const MethodChannel channel = MethodChannel(
    'plugins.flutter.io/url_launcher',
  );
  final List<String> urls = [];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    if (call.method == 'launch') {
      urls.add((call.arguments as Map<Object?, Object?>)['url']! as String);
    }
    return true;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return urls;
}

void main() {
  group('İhale İlanları', () {
    test('örnek veri en yeni ilanla başlar ve resmi siteye bağlanır', () async {
      final List<Tender> items = await const MockTenderRepository().fetchAll();
      expect(items, hasLength(10));
      for (int i = 1; i < items.length; i++) {
        expect(
          items[i - 1].publishedAt.isBefore(items[i].publishedAt),
          isFalse,
        );
      }
      for (final Tender item in items) {
        expect(item.officialUrl.host, 'www.agri.bel.tr');
        expect(item.officialUrl.path, endsWith('/${item.id}/'));
      }
    });

    testWidgets('ana sayfa kartı listeyi açar', (tester) async {
      await pumpApp(tester);
      await openTenders(tester);

      expect(find.byType(ModuleHeader), findsOneWidget);
      expect(find.byType(TenderTile), findsNWidgets(10));
      expect(find.text('Son 10 ilan'), findsOneWidget);
      expect(find.text('Taksi Durağı ve Büfe'), findsOneWidget);
    });

    testWidgets('detay resmi ilanı açar', (tester) async {
      final List<String> urls = captureLaunches(tester);
      await pumpApp(tester);
      await openTenders(tester);

      await tester.tap(find.text('70 Ton Kömür'));
      await tester.pumpAndSettle();
      expect(find.text('İhale Detayı'), findsOneWidget);
      expect(find.text('24 Ocak 2018'), findsOneWidget);

      await tester.tap(find.text('Resmi İlanı Aç'));
      await tester.pumpAndSettle();
      expect(urls, ['https://www.agri.bel.tr/ihale/70-ton-komur/6/']);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(TenderTile), findsNWidgets(10));
    });

    testWidgets('ihale numarası ve özet gösterilir', (tester) async {
      await pumpApp(tester);
      await openTenders(tester);

      await tester.tap(find.textContaining('845 ada'));
      await tester.pumpAndSettle();
      expect(find.text('E-62589961-754-51231'), findsOneWidget);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('36 adet işyerinin'));
      await tester.pumpAndSettle();
      expect(find.textContaining('açık teklif usulüyle'), findsOneWidget);
    });

    testWidgets('yükleme hatasında mesaj ve site bağlantısı kalır', (
      tester,
    ) async {
      await pumpApp(tester, tenders: _FailingTenderRepository());
      await openTenders(tester);

      expect(
          find.textContaining('İhale ilanları yüklenemedi.'), findsOneWidget);
      expect(find.text('Tüm İlanlar (agri.bel.tr)'), findsOneWidget);
    });

    testWidgets('aramada ihale ilanları çıkar', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byType(TextField), 'kömür');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.textContaining('İhale İlanları ('), findsOneWidget);
      expect(find.text('70 Ton Kömür'), findsOneWidget);
    });
  });

  group('Rakamlarla Belediyemiz', () {
    testWidgets('ana sayfanın en altında üç sayı gösterilir', (tester) async {
      await pumpApp(tester);

      expect(find.text('Rakamlarla Belediyemiz'), findsOneWidget);
      for (final (String value, String label) in [
        ('121', 'Araç Filosu'),
        ('44', 'Yeşil Alan'),
        ('94', 'Ulaşım Aracı'),
      ]) {
        expect(find.text(value), findsOneWidget);
        expect(find.text(label), findsOneWidget);
      }

      // Sayfadaki son bölüm.
      final double statsTop =
          tester.getTopLeft(find.byType(StatisticsSection)).dy;
      final double contactsTop =
          tester.getTopLeft(find.text('Belediye Santral & Su Arıza')).dy;
      expect(statsTop, greaterThan(contactsTop));
    });

    testWidgets('dar ekranda ve büyük yazıda taşmaz', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(960, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const AgriBelediyesiApp());
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byType(StatisticsSection),
        find.byKey(const PageStorageKey<String>('home-list')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ulaşım Aracı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
