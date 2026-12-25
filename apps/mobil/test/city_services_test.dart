import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/contacts/presentation/widgets/contact_tile.dart';
import 'package:agri_belediyesi/features/contacts/presentation/widgets/hotline_card.dart';
import 'package:agri_belediyesi/features/obituaries/data/repositories/obituary_repository.dart';
import 'package:agri_belediyesi/features/obituaries/presentation/widgets/obituary_card.dart';
import 'package:agri_belediyesi/features/pharmacies/data/repositories/pharmacy_repository.dart';
import 'package:agri_belediyesi/features/pharmacies/presentation/widgets/pharmacy_card.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// İlk istekte hata, sonrakilerde veri döndürür.
class _FlakyObituaryRepository extends MockObituaryRepository {
  bool _failed = false;

  @override
  Future<List<Obituary>> fetchCurrent() async {
    if (!_failed) {
      _failed = true;
      throw Exception('bağlantı yok');
    }
    return super.fetchCurrent();
  }
}

Future<void> openModule(
  WidgetTester tester,
  String name, {
  ObituaryRepository obituaries = const MockObituaryRepository(),
  PharmacyRepository pharmacies = const MockPharmacyRepository(),
}) async {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      obituaryRepository: obituaries,
      pharmacyRepository: pharmacies,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Şehir'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Yarının ve dünün ilanı; dünkünde isteğe bağlı bilgiler yoktur.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  static Map<String, dynamic> _item(String name, int dayOffset) => {
        'fullName': name,
        'age': dayOffset > 0 ? 80 : null,
        'neighborhood': 'Fatih Mahallesi',
        'funeralDate': DateFormatter.isoDate(
          TurkeyTime.now().add(Duration(days: dayOffset)),
        ),
        'status': dayOffset > 0 ? 'fridayPrayer' : 'yeniVakit',
        'mosque': 'Ulu Camii',
        'cemetery': 'Şehir Mezarlığı',
        'condolenceAddress': dayOffset > 0 ? 'Taziye Evi' : null,
      };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    expect(path, '/api/obituaries');
    return [_item('Ali Kaya', 1), _item('Veli Kaya', -1)];
  }
}

/// Şu an süren nöbet; [isEmpty] ise nöbet girilmemiştir.
class _FakePharmacyApi extends ApiClient {
  _FakePharmacyApi({this.isEmpty = false})
      : super(baseUrl: Uri.parse('http://api.test'));

  final bool isEmpty;

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    expect(path, '/api/pharmacies/on-duty');
    final DateTime now = DateTime.now().toUtc();
    String at(int hours) => now.add(Duration(hours: hours)).toIso8601String();
    return {
      'date': '2026-12-25',
      'startsAt': isEmpty ? null : at(-1),
      'endsAt': isEmpty ? null : at(5),
      'pharmacies': [
        if (!isEmpty)
          {
            'name': 'Aras Eczanesi',
            'district': 'merkez',
            'phone': '0472 216 00 00',
            'address': 'Kağızman Caddesi',
          },
      ],
    };
  }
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

    testWidgets('API ilanları cenaze gününe göre gruplanır', (tester) async {
      await openModule(
        tester,
        'Vefat İlanları',
        obituaries: ApiObituaryRepository(_FakeApi()),
      );

      expect(find.text('1 Defin İlanı'), findsNWidgets(2));
      expect(find.textContaining('Bugün'), findsNothing);
      expect(find.text('Ali Kaya (80)'), findsOneWidget);
      expect(find.text('Cuma Namazı'), findsOneWidget);
      expect(find.text('Veli Kaya'), findsOneWidget);
      expect(find.textContaining('Taziye:'), findsOneWidget);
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
    testWidgets('API nöbeti gösterilir, süren nöbet Açık görünür', (
      tester,
    ) async {
      await openModule(
        tester,
        'Nöbetçi Eczaneler',
        pharmacies: ApiPharmacyRepository(_FakePharmacyApi()),
      );
      expect(find.text('Aras Eczanesi'), findsOneWidget);
      expect(find.text('Açık'), findsOneWidget);
      expect(find.text('25 Aralık 2026'), findsOneWidget);
    });

    testWidgets('nöbet girilmemişse saat gösterilmez', (tester) async {
      await openModule(
        tester,
        'Nöbetçi Eczaneler',
        pharmacies: ApiPharmacyRepository(_FakePharmacyApi(isEmpty: true)),
      );
      expect(find.byType(PharmacyCard), findsNothing);
      expect(find.textContaining(' – '), findsNothing);
      expect(
        find.text('Merkez için nöbetçi eczane bilgisi bulunmuyor.'),
        findsOneWidget,
      );
    });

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
