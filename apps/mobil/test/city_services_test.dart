import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/contacts/presentation/widgets/contact_tile.dart';
import 'package:agri_belediyesi/features/contacts/presentation/widgets/hotline_card.dart';
import 'package:agri_belediyesi/features/obituaries/data/models/obituary.dart';
import 'package:agri_belediyesi/features/obituaries/data/repositories/obituary_repository.dart';
import 'package:agri_belediyesi/features/obituaries/presentation/widgets/obituary_card.dart';
import 'package:agri_belediyesi/features/pharmacies/presentation/widgets/pharmacy_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// İlk istekte hata, sonrakilerde veri döndürür.
class _FlakyObituaryRepository extends MockObituaryRepository {
  bool _failed = false;

  @override
  Future<DailyObituaries> fetchToday() async {
    if (!_failed) {
      _failed = true;
      throw Exception('bağlantı yok');
    }
    return super.fetchToday();
  }
}

Future<void> openModule(
  WidgetTester tester,
  String name, {
  ObituaryRepository obituaries = const MockObituaryRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(obituaryRepository: obituaries));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Dış uygulamaya gönderilen adresleri yakalar; gerçek arama yapılmaz.
List<String> captureLaunches(WidgetTester tester, {bool succeeds = true}) {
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
    return succeeds;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return urls;
}

void main() {
  group('Vefat İlanları', () {
    testWidgets('günün ilanları listelenir', (tester) async {
      await openModule(tester, 'Vefat İlanları');

      expect(find.byType(ObituaryCard), findsNWidgets(3));
      expect(find.text('Bugün 3 Defin İlanı'), findsOneWidget);
      expect(find.text('Fatma Demir (71)'), findsOneWidget);
      expect(find.text('Merkez Camii · Şehir Mezarlığı'), findsOneWidget);
      expect(find.text('Defin Tamamlandı'), findsOneWidget);
    });

    testWidgets('isim ve mahalleye göre aranır', (tester) async {
      await openModule(tester, 'Vefat İlanları');

      for (final String query in ['YILDIZ', 'fatih']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.byType(ObituaryCard), findsOneWidget, reason: query);
        expect(find.text('Mehmet Sıddık Yıldız (84)'), findsOneWidget);
      }

      await tester.enterText(find.byType(TextField), 'olmayan');
      await tester.pumpAndSettle();
      expect(find.text('Aramanıza uygun ilan bulunamadı.'), findsOneWidget);
    });

    testWidgets('yükleme hatasında tekrar denenebilir', (tester) async {
      await openModule(
        tester,
        'Vefat İlanları',
        obituaries: _FlakyObituaryRepository(),
      );

      await tester.tap(find.textContaining('yüklenemedi.'));
      await tester.pumpAndSettle();
      expect(find.byType(ObituaryCard), findsNWidgets(3));
    });
  });

  group('Nöbetçi Eczaneler', () {
    testWidgets('ilçe seçimi listeyi değiştirir', (tester) async {
      await openModule(tester, 'Nöbetçi Eczaneler');

      expect(find.byType(PharmacyCard), findsNWidgets(2));
      expect(find.text('18:00 – 08:00 Nöbetçi'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Tümü'), findsNothing);

      final Finder patnos = find.widgetWithText(ChoiceChip, 'Patnos');
      await tester.ensureVisible(patnos);
      await tester.pumpAndSettle();
      await tester.tap(patnos);
      await tester.pumpAndSettle();
      expect(find.byType(PharmacyCard), findsNothing);
      expect(
        find.text('Patnos için nöbetçi eczane bilgisi bulunmuyor.'),
        findsOneWidget,
      );
    });

    testWidgets('Ağrı\'nın sekiz ilçesi sırayla listelenir', (tester) async {
      await openModule(tester, 'Nöbetçi Eczaneler');

      const List<String> districts = [
        'Merkez',
        'Diyadin',
        'Doğubayazıt',
        'Eleşkirt',
        'Hamur',
        'Patnos',
        'Taşlıçay',
        'Tutak',
      ];
      final List<String> labels = [
        for (final ChoiceChip chip
            in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
          (chip.label as Text).data!,
      ];
      expect(labels, districts);
    });

    testWidgets('Yol Tarifi solda ve koyu, Eczaneyi Ara sağda', (tester) async {
      await openModule(tester, 'Nöbetçi Eczaneler');

      final Finder card = find.byType(PharmacyCard).first;
      final Finder directions =
          find.descendant(of: card, matching: find.text('Yol Tarifi'));
      final Finder call =
          find.descendant(of: card, matching: find.text('Eczaneyi Ara'));
      expect(
        tester.getCenter(directions).dx,
        lessThan(tester.getCenter(call).dx),
      );

      Color background(Finder label) {
        final Material material = tester.widget(
          find.ancestor(of: label, matching: find.byType(Material)).first,
        );
        return material.color!;
      }

      final ColorScheme scheme = Theme.of(tester.element(card)).colorScheme;
      expect(background(directions), scheme.primary);
      expect(background(call), isNot(scheme.primary));
    });

    testWidgets('arama ve yol tarifi doğru bağlantıyı açar', (tester) async {
      final List<String> urls = captureLaunches(tester);
      await openModule(tester, 'Nöbetçi Eczaneler');

      await tester.tap(find.text('Eczaneyi Ara').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yol Tarifi').first);
      await tester.pumpAndSettle();

      expect(urls, hasLength(2));
      expect(urls.first, 'tel:04722153412');
      final Uri map = Uri.parse(urls.last);
      expect(map.path, '/maps/dir/');
      expect(
        map.queryParameters['destination'],
        startsWith('Şifa Eczanesi, Cumhuriyet Caddesi No:42'),
      );
    });
  });

  group('Önemli Telefonlar', () {
    testWidgets('tüm hatlar gösterilir ve dokununca aranır', (tester) async {
      final List<String> urls = captureLaunches(tester);
      await openModule(tester, 'Önemli Telefonlar');

      expect(find.byType(HotlineCard), findsNWidgets(2));
      expect(find.byType(ContactTile), findsNWidgets(6));

      await tester.tap(find.text('Su Arıza'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zabıta Müdürlüğü'));
      await tester.pumpAndSettle();
      expect(urls, ['tel:185', 'tel:04722151285']);
    });

    testWidgets('arama açılamazsa bilgi verilir', (tester) async {
      captureLaunches(tester, succeeds: false);
      await openModule(tester, 'Önemli Telefonlar');

      await tester.tap(find.text('Su Arıza'));
      await tester.pump();
      await tester.pump();
      expect(find.text('185 numarası aranamadı.'), findsOneWidget);
    });
  });
}
