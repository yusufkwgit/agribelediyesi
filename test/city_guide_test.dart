import 'dart:convert';
import 'dart:io';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/navigation_tile.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_guide.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_place.dart';
import 'package:agri_belediyesi/features/city_guide/data/repositories/city_guide_repository.dart';
import 'package:agri_belediyesi/features/city_guide/presentation/widgets/city_image_tile.dart';
import 'package:agri_belediyesi/features/city_guide/presentation/widgets/city_section_card.dart';
import 'package:agri_belediyesi/features/home/data/home_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _PopulationRepository implements CityGuideRepository {
  @override
  Future<CityGuide> fetchGuide() async => const CityGuide(
        topics: [],
        places: [CityPlace(name: 'Örnek Mahallesi', population: 12345)],
      );
}

Future<void> openFromCityTab(
  WidgetTester tester,
  String name, {
  CityGuideRepository repository = const AssetCityGuideRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 12000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(cityGuideRepository: repository));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  // Önbellekteki Future, önceki testin sahte zaman bölgesine bağlı kalır.
  setUp(rootBundle.clear);

  group('city_guide.json', () {
    final Map<String, dynamic> json =
        jsonDecode(File('assets/data/city_guide.json').readAsStringSync())
            as Map<String, dynamic>;
    final CityGuide guide = CityGuide.fromJson(json);

    test('fromJson ve toJson birbirinin tersidir', () {
      expect(guide.toJson(), json);
    });

    test('Şehir sekmesindeki her konunun içeriği vardır', () {
      final Iterable<String> ids = HomeContent.aboutCity
          .map((item) => item.slug)
          .where((slug) => !{'mahalleler', 'eski-fotograflar'}.contains(slug));
      expect(guide.topics.map((topic) => topic.id), ids);
      for (final topic in guide.topics) {
        for (final section in topic.sections) {
          expect(
            section.paragraphs.length +
                section.items.length +
                section.images.length,
            greaterThan(0),
            reason: section.heading,
          );
        }
      }
      expect(guide.places, hasLength(18));
    });

    test('tüm görseller pakete eklenmiştir', () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      final images = [
        ...guide.photos,
        for (final topic in guide.topics)
          for (final section in topic.sections) ...section.images,
      ];
      expect(guide.photos, hasLength(8));
      for (final image in images) {
        expect(File(image.asset).existsSync(), isTrue, reason: image.asset);
        expect(pubspec, contains('- ${image.asset}\n'));
      }
    });

    test('paragraflar kısadır, tekrar ve web kalıntısı içermez', () {
      final List<String> paragraphs = [
        for (final topic in guide.topics)
          for (final section in topic.sections) ...section.paragraphs,
      ];
      expect(paragraphs.toSet(), hasLength(paragraphs.length));
      for (final String text in paragraphs) {
        expect(text.length, lessThan(450), reason: text);
        expect(text, isNot(contains('http')));
        expect(text, isNot(contains('  ')));
      }
    });
  });

  testWidgets('tarihçe ve harita görselleri gösterilir ve büyütülür', (
    tester,
  ) async {
    Finder picture(String name) => find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(name),
        );

    await openFromCityTab(tester, 'Tarihçe');
    await tester.scrollUntilVisible(
      picture('ishak_pasa_sarayi.jpg'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Eski Fotoğraflarla Ağrı'), findsNothing);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coğrafi Konum'));
    await tester.pumpAndSettle();
    expect(picture('agri_siyasi_harita.jpg'), findsOneWidget);
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/data/fotograflar/agri_siyasi_harita.jpg'),
        tester.element(picture('agri_siyasi_harita.jpg')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(picture('agri_siyasi_harita.jpg'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('eski fotoğraflar ayrı sayfada gösterilir', (tester) async {
    await openFromCityTab(tester, 'Eski Fotoğraflarla Ağrı');

    expect(find.byType(CityImageTile), findsNWidgets(8));
    expect(find.text('Cumhuriyet Caddesi (renklendirilmiş)'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(CityImageTile).first,
        matching: find.byType(GestureDetector),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('beş konu ortak detay sayfasında açılır', (tester) async {
    await openFromCityTab(tester, 'Tarihçe');
    expect(find.text('Urartular Dönemi'), findsOneWidget);

    const Map<String, String> headings = {
      'Coğrafi Konum': 'Genel Bilgiler',
      'Ekonomik Durum': 'Madenler',
      'Kültür Sanat': 'Nuh Tufanı',
      'Turizm': 'Kara Diken Efsanesi',
    };
    for (final MapEntry(key: name, value: heading) in headings.entries) {
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.text(heading), findsOneWidget, reason: name);
      expect(find.byType(CitySectionCard), findsWidgets);
      final NavigationBar bar = tester.widget(find.byType(NavigationBar));
      expect(bar.selectedIndex, 3);
    }
  });

  testWidgets('mahalle araması Türkçe harflere duyarsızdır', (tester) async {
    await openFromCityTab(tester, 'Mahallelerimiz');
    expect(find.byType(NavigationTile), findsNWidgets(18));

    for (final String query in ['SITKIYE', 'sıtkıye', 'Sitkiye']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationTile), findsOneWidget, reason: query);
      expect(find.text('Sıtkıye Mahallesi'), findsOneWidget, reason: query);
    }

    await tester.enterText(find.byType(TextField), 'olmayan');
    await tester.pumpAndSettle();
    expect(find.text('Aramanıza uygun mahalle bulunamadı.'), findsOneWidget);
  });

  testWidgets('nüfus verisi yoksa alt pencere bunu belirtir', (tester) async {
    await openFromCityTab(tester, 'Mahallelerimiz');
    await tester.tap(find.text('Fırat Mahallesi'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Nüfus bilgisi henüz eklenmedi.'), findsOneWidget);
  });

  testWidgets('nüfus verisi varsa biçimlendirilerek gösterilir', (
    tester,
  ) async {
    await openFromCityTab(
      tester,
      'Mahallelerimiz',
      repository: _PopulationRepository(),
    );
    expect(find.text('Nüfus: 12.345'), findsOneWidget);

    await tester.tap(find.text('Örnek Mahallesi'));
    await tester.pumpAndSettle();
    expect(find.text('12.345 kişi'), findsOneWidget);
  });
}
