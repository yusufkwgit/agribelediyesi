import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/constants/app_constants.dart';
import 'package:agri_belediyesi/features/home/presentation/pages/home_page.dart';
import 'package:agri_belediyesi/features/transport/presentation/widgets/qr_preview.dart';
import 'package:agri_belediyesi/shared/providers/theme_provider.dart';
import 'package:agri_belediyesi/shared/utils/screen_brightness.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
}

Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

/// Parlaklık kanalına gelen çağrıları kaydeder.
List<String> captureBrightness(WidgetTester tester) {
  final List<String> calls = [];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    ScreenBrightness.channel,
    (call) async {
      calls.add(call.method);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(ScreenBrightness.channel, null),
  );
  return calls;
}

void main() {
  group('Koyu tema', () {
    test('anahtar temayı değiştirir ve dinleyicileri uyarır', () {
      final ThemeProvider provider = ThemeProvider();
      int notified = 0;
      provider.addListener(() => notified++);

      expect(provider.mode, ThemeMode.light);
      provider.setDark(true);
      expect(provider.mode, ThemeMode.dark);
      provider.setDark(true);
      provider.toggle();
      expect(provider.isDark, isFalse);
      expect(notified, 2);
    });

    testWidgets('Profil sekmesindeki anahtar koyu paleti uygular', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapNav(tester, 'Profil');
      await tester.scrollUntilVisible(
        find.text('Koyu Tema'),
        200,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Koyu Tema'), findsOneWidget);

      BuildContext pageContext() => tester.element(find.text('Koyu Tema'));
      expect(pageContext().palette.background, AppPalette.light.background);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(Theme.of(pageContext()).brightness, Brightness.dark);
      expect(pageContext().palette.background, AppPalette.dark.background);

      // Diğer sekmeler de koyu temada açılır.
      await tapNav(tester, 'Ana Sayfa');
      final BuildContext home = tester.element(find.text('E-Belediye'));
      expect(Theme.of(home).brightness, Brightness.dark);
    });
  });

  testWidgets('ana sayfadaki buton koyu ve açık tema arasında geçer', (
    tester,
  ) async {
    await pumpApp(tester);
    Brightness brightness() =>
        Theme.of(tester.element(find.text('E-Belediye'))).brightness;
    expect(brightness(), Brightness.light);

    await tester.tap(find.byTooltip('Koyu temaya geç'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);

    await tester.tap(find.byTooltip('Açık temaya geç'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
  });

  group('Ana sayfa arka planı', () {
    double? backgroundOpacity(WidgetTester tester) {
      final DecoratedBox box = tester.widget(
        find.byKey(const ValueKey<String>('home-background')),
      );
      return (box.decoration as BoxDecoration).image?.opacity;
    }

    test('görsel uygulama paketinde', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final ByteData data = await rootBundle.load(AppAssets.homeBackground);
      expect(data.lengthInBytes, greaterThan(0));
    });

    testWidgets('yalnızca ana sayfada, temaya göre düşük opaklıkta', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(backgroundOpacity(tester), HomePage.backgroundOpacityLight);
      expect(HomePage.backgroundOpacityLight, lessThanOrEqualTo(0.2));

      await tester.tap(find.byTooltip('Koyu temaya geç'));
      await tester.pumpAndSettle();
      expect(backgroundOpacity(tester), HomePage.backgroundOpacityDark);

      await tapNav(tester, 'Şehir');
      expect(
        find.byKey(const ValueKey<String>('home-background')).hitTestable(),
        findsNothing,
      );
    });
  });

  group('QR parlaklığı', () {
    testWidgets('QR açılınca %100, sekmeden çıkınca eski haline döner', (
      tester,
    ) async {
      final List<String> calls = captureBrightness(tester);
      await pumpApp(tester);
      expect(calls, isEmpty);

      await tapNav(tester, 'QR Okut');
      expect(find.byType(QrPreview), findsOneWidget);
      expect(calls, ['setMax']);

      await tapNav(tester, 'Şehir');
      expect(calls, ['setMax', 'restore']);

      await tapNav(tester, 'QR Okut');
      expect(calls, ['setMax', 'restore', 'setMax']);
    });

    testWidgets('QR üstünde sayfa açılınca geri alınır, dönünce artar', (
      tester,
    ) async {
      final List<String> calls = captureBrightness(tester);
      await pumpApp(tester);
      await tapNav(tester, 'QR Okut');

      await tester.tap(find.text('Otobüs Hatları'));
      await tester.pumpAndSettle();
      expect(calls, ['setMax', 'restore']);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(calls, ['setMax', 'restore', 'setMax']);
    });

    testWidgets('kanal yoksa hata vermez', (tester) async {
      await pumpApp(tester);
      await tapNav(tester, 'QR Okut');
      expect(tester.takeException(), isNull);
      expect(find.byType(QrPreview), findsOneWidget);
    });
  });
}
