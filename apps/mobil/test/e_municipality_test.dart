import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/widgets/module_header.dart';
import 'package:agri_belediyesi/core/widgets/navigation_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ana sayfadaki kartla E-Belediye sayfasını açar; dış uygulamaya gönderilen adresleri yakalar.
Future<List<String>> openTab(
  WidgetTester tester, {
  bool succeeds = true,
}) async {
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

  tester.view.physicalSize = const Size(1080, 5400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('E-Belediye'));
  await tester.pumpAndSettle();
  return urls;
}

void main() {
  testWidgets('ana sayfadaki E-Belediye kartı sayfayı açar, geri dönülür', (
    tester,
  ) async {
    await openTab(tester);

    final NavigationBar bar = tester.widget(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(find.byType(ModuleHeader), findsOneWidget);
    expect(find.text('Hızlı Ödeme'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('E-Belediye İşlemleri'), findsOneWidget);
  });

  testWidgets('hizmetler resmi sitelerdeki sayfaları açar', (tester) async {
    final List<String> urls = await openTab(tester);
    expect(find.byType(NavigationTile), findsNWidgets(13));

    await tester.tap(find.text('Hızlı Ödeme'));
    await tester.tap(find.text('Borç İşlemleri'));
    await tester.pumpAndSettle();
    expect(urls, [
      'https://ebelediye.agri.bel.tr/fast-payment',
      'https://www.turkiye.gov.tr/agri-belediyesi-borc-islemleri-v3',
    ]);
  });

  testWidgets('sayfa açılamazsa bilgi mesajı gösterilir', (tester) async {
    await openTab(tester, succeeds: false);

    await tester.tap(find.text('Meclis Kararları'));
    await tester.pumpAndSettle();
    expect(find.text('Meclis Kararları sayfası açılamadı.'), findsOneWidget);
  });
}
