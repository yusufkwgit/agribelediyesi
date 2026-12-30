import 'dart:io';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/core/localization/app_language.dart';
import 'package:agri_belediyesi/core/localization/kurmanji.dart';
import 'package:agri_belediyesi/features/pharmacies/presentation/pages/pharmacies_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const AppLanguage _ku = AppLanguage.kurmanji;

Future<void> _pumpApp(
  WidgetTester tester, {
  AppLanguage language = _ku,
  Size size = const Size(1080, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AgriBelediyesiApp(initialLanguage: language));
  await tester.pumpAndSettle();
}

Future<void> _tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .last,
  );
  await tester.pumpAndSettle();
}

/// Koddaki metinler; art arda yazılmış parçalar birleştirilir.
String _source(String path) => [
      for (final FileSystemEntity file
          in Directory(path).listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('kurmanji.dart'))
          file.readAsStringSync(),
    ].join('\n').replaceAll(RegExp(r"'\s*\n\s*'"), '');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Çeviri', () {
    test('karşılığı olmayan metin Türkçe kalır', () {
      expect(_ku.tr('Çevrilmemiş metin'), 'Çevrilmemiş metin');
      expect(AppLanguage.turkish.tr('Ana Sayfa'), 'Ana Sayfa');
      expect(_ku.tr('Ana Sayfa'), 'Destpêk');
    });

    test('alanlar iki dilde de doldurulur', () {
      const String text = '{saat} Nöbetçi';
      expect(AppLanguage.turkish.tr(text, {'saat': '18:00'}), '18:00 Nöbetçi');
      expect(_ku.tr(text, {'saat': '18:00'}), 'Nobedar 18:00');
      for (final MapEntry(:key, :value) in kurmanjiTexts.entries) {
        Set<String?> fields(String text) => {
              for (final Match match in RegExp(r'\{\w+\}').allMatches(text))
                match[0],
            };
        expect(fields(value), fields(key), reason: key);
      }
    });

    test('tarihte ay adı seçili dildedir', () {
      final DateTime date = DateTime(2026, 12, 9, 14);
      expect(AppLanguage.turkish.date(date), '09 Aralık 2026');
      expect(_ku.dateTime(date), '09 Kanûn 2026 · 14:00');
      expect(kurmanjiMonths, hasLength(12));
    });

    test('ekranlarda işaretlenen her metnin Kürtçesi vardır', () {
      final RegExp call = RegExp(
        r"""\btr\(\s*(?:'([^'\n]*)'|"([^"\n]*)")""",
      );
      final Set<String> used = {
        for (final Match match in call.allMatches(_source('lib')))
          match[1] ?? match[2]!,
      };
      expect(used.length, greaterThan(80));
      expect(used.difference(kurmanjiTexts.keys.toSet()), isEmpty);
    });

    test('Türkçesi değişmiş, kullanılmayan çeviri yoktur', () {
      final String source =
          _source('lib') + _source('../../packages/ortak/lib');
      expect(
        [
          for (final String text in kurmanjiTexts.keys)
            if (!source.contains("'$text'") && !source.contains('"$text"'))
              text,
        ],
        isEmpty,
      );
    });
  });

  group('Dil seçimi', () {
    testWidgets('varsayılan Türkçedir; Profil’den değişir ve saklanır', (
      tester,
    ) async {
      expect(await LanguageProvider.readSaved(), AppLanguage.turkish);
      await _pumpApp(tester, language: AppLanguage.turkish);
      await _tapNav(tester, 'Profil');
      expect(find.text('Misafir Kullanıcı'), findsOneWidget);

      await _scrollTo(tester, find.text('Kurmancî'));
      expect(find.text('Dil / Ziman'), findsOneWidget);
      await tester.tap(find.text('Kurmancî'));
      await tester.pumpAndSettle();

      expect(find.text('Dil / Ziman'), findsOneWidget);
      expect(find.text('Dirûvê Tarî'), findsOneWidget);
      expect(find.text('Destpêk'), findsOneWidget);
      expect(await LanguageProvider.readSaved(), _ku);

      await tester.tap(find.text('Türkçe'));
      await tester.pumpAndSettle();
      expect(find.text('Ana Sayfa'), findsOneWidget);
      expect(await LanguageProvider.readSaved(), AppLanguage.turkish);
    });

    test('bilinmeyen kayıt Türkçe açılır', () async {
      SharedPreferences.setMockInitialValues({'app_language': 'xx'});
      expect(await LanguageProvider.readSaved(), AppLanguage.turkish);
    });
  });

  // Dar ekranda uzun Kürtçe metin taşarsa bu testler hata verir.
  for (final (String name, Size size) in [
    ('normal', const Size(1080, 2400)),
    ('dar', const Size(960, 1700)),
  ]) {
    group('Kürtçe ekranlar ($name)', () {
      testWidgets('Ana Sayfa', (tester) async {
        await _pumpApp(tester, size: size);
        expect(find.text('Portala Xizmeta Hemwelatiyan'), findsOneWidget);
        await _scrollTo(tester, find.text('Dermanxane (Nobedar)'));
        await _scrollTo(tester, find.text('Daxuyaniyên Nû'));
        await _scrollTo(tester, find.text('Qada Kesk'));
      });

      testWidgets('Nöbetçi Eczaneler', (tester) async {
        await _pumpApp(tester, size: size);
        await _scrollTo(tester, find.text('Dermanxane (Nobedar)'));
        await tester.tap(find.text('Dermanxane (Nobedar)'));
        await tester.pumpAndSettle();
        expect(find.byType(PharmaciesPage), findsOneWidget);
        expect(find.text('Navend'), findsOneWidget);
        expect(find.text('Rê Nîşan Bide'), findsWidgets);
        expect(find.text('Telefon Bike'), findsWidgets);
        expect(find.byTooltip('Vegere'), findsOneWidget);
      });

      testWidgets('Beyaz Masa, form ve talep detayı', (tester) async {
        await _pumpApp(tester, size: size);
        await _tapNav(tester, 'Maseya Spî');
        await tester.tap(find.text('Daxwazeke Nû Çêke'));
        await tester.pumpAndSettle();
        expect(find.text('Mijarê hilbijêrin'), findsOneWidget);
        await _scrollTo(tester, find.text('Daxwazê Bişîne'));
        // KVKK bilgilendirmesi onaylı çeviriye kadar Türkçedir.
        expect(find.textContaining('Bilgileriniz, fotoğraf'), findsOneWidget);
        await tester.tap(find.text('Daxwazê Bişîne'));
        await tester.pumpAndSettle();
        expect(
          find.text('Hejmareke telefonê ya derbasdar binivîsin.'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Vegere'));
        await tester.pumpAndSettle();
        await _scrollTo(tester, find.text('Ronîkirin'));
        await tester.tap(find.text('Ronîkirin'));
        await tester.pumpAndSettle();
        await _scrollTo(tester, find.text('Bersiva Şaredariyê'));
        // Belediyenin yazdığı yanıt çevrilmez.
        await _scrollTo(tester, find.text('Ekibimiz yönlendirildi.'));
        await _scrollTo(tester, find.textContaining('Îlon 2026').last);
      });

      testWidgets('Profil', (tester) async {
        await _pumpApp(tester, size: size);
        await _tapNav(tester, 'Profîl');
        expect(find.text('Bikarhênerê Mêvan'), findsOneWidget);
        await _scrollTo(tester, find.text('Kurmancî'));
      });
    });
  }

  testWidgets('Flutter’ın hazır metinleri seçili dildedir', (tester) async {
    await _pumpApp(tester);
    BuildContext context = tester.element(find.byType(NavigationBar));
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Kopî bike');
    // Kürtçesi olmayan hazır metin de Türkçedir.
    expect(MaterialLocalizations.of(context).alertDialogLabel, 'Uyarı');

    await _pumpAppAgain(tester);
    context = tester.element(find.byType(NavigationBar));
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Kopyala');
  });
}

Future<void> _pumpAppAgain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(const AgriBelediyesiApp());
  await tester.pumpAndSettle();
}
