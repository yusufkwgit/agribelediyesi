import 'dart:convert';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_guide.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_place.dart';
import 'package:agri_belediyesi/features/city_guide/data/repositories/city_guide_repository.dart';
import 'package:agri_belediyesi/features/white_desk/data/models/citizen_request.dart';
import 'package:agri_belediyesi/features/white_desk/data/repositories/white_desk_repository.dart';
import 'package:agri_belediyesi/features/white_desk/presentation/widgets/prototype_notice.dart';
import 'package:agri_belediyesi/features/white_desk/presentation/widgets/request_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _OfflineWhiteDeskRepository extends MockWhiteDeskRepository {
  @override
  Future<CitizenRequest> submit(RequestDetails details) async =>
      throw Exception('bağlantı yok');
}

class _SinglePlaceRepository implements CityGuideRepository {
  @override
  Future<CityGuide> fetchGuide() async => const CityGuide(
        topics: [],
        places: [CityPlace(name: 'Örnek Mahallesi')],
      );
}

Future<void> openTab(
  WidgetTester tester, {
  WhiteDeskRepository? repository,
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      cityGuideRepository: _SinglePlaceRepository(),
      whiteDeskRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
  await tapText(tester, 'Beyaz Masa');
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String field, String text) =>
    tester.enterText(find.byKey(ValueKey<String>('request-$field')), text);

/// Formu açıp geçerli bilgilerle doldurur ve gönderir.
Future<void> submitForm(WidgetTester tester) async {
  await tapText(tester, 'Yeni Talep Oluştur');
  await tester.tap(find.byType(DropdownButtonFormField<RequestCategory>));
  await tester.pumpAndSettle();
  await tapText(tester, 'Temizlik ve Çöp');
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tapText(tester, 'Örnek Mahallesi');
  await enter(tester, 'address', 'Pazar yeri girişi');
  await enter(tester, 'description', 'Çöp konteyneri iki gündür dolu.');
  await enter(tester, 'name', 'Deneme Kişi');
  await enter(tester, 'phone', '0500 000 00 01');
  await tapText(tester, 'Talebi Oluştur');
}

void main() {
  testWidgets('sekme uyarıyı, hatları ve örnek talepleri gösterir', (
    tester,
  ) async {
    await openTab(tester);

    expect(find.byType(PrototypeNotice), findsOneWidget);
    expect(find.text('153'), findsOneWidget);
    expect(find.text('185'), findsOneWidget);
    expect(find.byType(RequestTile), findsNWidgets(2));

    await tapText(tester, 'Aydınlatma');
    expect(find.text('Talep Detayı'), findsOneWidget);
    expect(find.text('Abide Mahallesi'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
  });

  testWidgets('boş veya hatalı form gönderilmez', (tester) async {
    await openTab(tester);
    await tapText(tester, 'Yeni Talep Oluştur');
    await enter(tester, 'description', 'kısa');
    await enter(tester, 'phone', '12345');
    await tapText(tester, 'Talebi Oluştur');

    expect(find.text('Konu seçin.'), findsOneWidget);
    expect(find.text('Mahalle seçin.'), findsOneWidget);
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(2));
    expect(find.text('En az 10 karakter yazın.'), findsOneWidget);
    expect(find.text('Geçerli bir telefon numarası girin.'), findsOneWidget);
  });

  testWidgets('oluşturulan talep detayda ve listede görünür', (tester) async {
    await openTab(tester);
    await submitForm(tester);

    expect(find.text('Talep Detayı'), findsOneWidget);
    expect(find.text('Çöp konteyneri iki gündür dolu.'), findsOneWidget);
    expect(find.byType(PrototypeNotice), findsOneWidget);

    // Form geçmişte kalmaz; Geri doğrudan sekmeye döner.
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestTile), findsNWidgets(3));
    expect(find.text('Temizlik ve Çöp'), findsOneWidget);
  });

  testWidgets('gönderim başarısızsa form korunur', (tester) async {
    await openTab(tester, repository: _OfflineWhiteDeskRepository());
    await submitForm(tester);

    expect(
      find.text('Talep oluşturulamadı. Lütfen tekrar deneyin.'),
      findsOneWidget,
    );
    expect(find.text('Pazar yeri girişi'), findsOneWidget);
  });

  test('talep JSON dönüşümünde bilgi kaybetmez', () async {
    for (final CitizenRequest item
        in await MockWhiteDeskRepository().fetchRequests()) {
      final Map<String, dynamic> json =
          jsonDecode(jsonEncode(item.toJson())) as Map<String, dynamic>;
      expect(CitizenRequest.fromJson(json).toJson(), json);
    }
  });
}
