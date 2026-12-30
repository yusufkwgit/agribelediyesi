import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/account/data/account_session.dart';
import 'package:agri_belediyesi/features/account/data/citizen_token_store.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_guide.dart';
import 'package:agri_belediyesi/features/city_guide/data/models/city_place.dart';
import 'package:agri_belediyesi/features/city_guide/data/repositories/city_guide_repository.dart';
import 'package:agri_belediyesi/features/white_desk/data/media_picker.dart';
import 'package:agri_belediyesi/features/white_desk/data/repositories/white_desk_repository.dart';
import 'package:agri_belediyesi/features/white_desk/presentation/widgets/request_tile.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1×1 PNG.
final Uint8List _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _SinglePlaceRepository implements CityGuideRepository {
  @override
  Future<CityGuide> fetchGuide() async => const CityGuide(
        topics: [],
        places: [CityPlace(name: 'Örnek Mahallesi')],
      );
}

/// Beyaz Masa uçlarını taklit eder.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  final Map<String, Map<String, dynamic>> requests = {};
  final List<FormBody> submitted = [];
  bool isOffline = false;
  String? lastToken;

  /// Fotoğraf uçlarının ilk isteği başarısız olur.
  bool isPhotoBroken = false;
  final List<(String, String?)> photoRequests = [];

  void add(
    String code, {
    String status = 'alindi',
    String? reply,
    List<String> photos = const [],
    String? afterPhoto,
    bool canRate = false,
  }) =>
      requests[code] = {
        'photos': photos,
        'afterPhoto': afterPhoto,
        'rating': null,
        'canRate': canRate,
        'trackingCode': code,
        'category': 'cleaning',
        'description': 'Çöp konteyneri dolu.',
        'neighborhood': 'Örnek Mahallesi',
        'status': status,
        'reply': reply,
        'createdAt': '2026-12-20T09:00:00Z',
        'updatedAt': '2026-12-20T09:00:00Z',
      };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    if (isOffline) throw const ApiException('Sunucuya ulaşılamadı.');
    lastToken = accessToken;
    if (path.endsWith('/rating')) {
      final Map<String, dynamic> request = requests[path.split('/')[3]]!;
      if (request['rating'] != null) {
        throw const ApiException('Zaten puanlandı.', statusCode: 409);
      }
      return request
        ..['rating'] = (body! as Map<String, Object?>)['rating']
        ..['canRate'] = false;
    }
    if (path == '/api/citizen/refresh') {
      return {
        'accessToken': 'a1',
        'refreshToken': 'r1',
        'user': {'email': 'ali@vatandas.test', 'fullName': 'Ali'},
      };
    }
    if (method == 'POST') {
      submitted.add(body! as FormBody);
      add('BM-AAAAA-22222');
      return requests['BM-AAAAA-22222'];
    }
    return requests[path.split('/').last] ??
        (throw const ApiException(
          'Bu koda ait talep bulunamadı.',
          statusCode: 404,
        ));
  }

  @override
  Future<Uint8List> fetchBytes(String path, {String? accessToken}) async {
    photoRequests.add((path, accessToken));
    if (isPhotoBroken) {
      isPhotoBroken = false;
      throw const ApiException('Sunucuya ulaşılamadı.');
    }
    return _photo;
  }
}

/// Sıradaki seçimleri verir; `null` ise cihaz hata verir.
class _FakePicker extends MediaPicker {
  _FakePicker({this.photos, this.video});

  final List<List<Uint8List>>? photos;
  final XFile? video;
  final List<(ImageSource, int)> asked = [];

  @override
  Future<List<Uint8List>> pickPhotos(
    ImageSource source, {
    required int limit,
  }) async {
    asked.add((source, limit));
    return (photos ?? (throw Exception('izin yok'))).removeAt(0);
  }

  @override
  Future<XFile?> pickVideo(ImageSource source) async =>
      video ?? (throw Exception('izin yok'));
}

class _HugeVideo extends XFile {
  _HugeVideo() : super('buyuk.mp4');

  @override
  Future<int> length() async => MediaPicker.maxVideoBytes + 1;
}

Future<void> openTab(
  WidgetTester tester, {
  WhiteDeskRepository? repository,
  MediaPicker? picker,
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      cityGuideRepository: _SinglePlaceRepository(),
      whiteDeskRepository: repository,
      mediaPicker: picker ?? _FakePicker(),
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

Future<void> select<T>(WidgetTester tester, String option) async {
  await tester.tap(find.byType(DropdownButtonFormField<T>));
  await tester.pumpAndSettle();
  await tapText(tester, option);
}

/// Formu açıp yalnızca zorunlu alanları doldurur.
Future<void> fillForm(WidgetTester tester) async {
  await tapText(tester, 'Yeni Talep Oluştur');
  await select<RequestCategory>(tester, 'Temizlik ve Çöp');
  await select<String>(tester, 'Örnek Mahallesi');
  await enter(tester, 'description', 'Çöp konteyneri dolu.');
  await enter(tester, 'phone', '0500 000 00 01');
}

Future<void> track(WidgetTester tester, String code) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('tracking-code')),
    code,
  );
  await tapText(tester, 'Sorgula');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('önce ve sonra fotoğrafı yan yana görünür, büyür', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi()
      ..isPhotoBroken = true
      ..add(
        'BM-BBBBB-22222',
        status: 'cozuldu',
        photos: ['f1', 'f2'],
        afterPhoto: 'f3',
      );
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await track(tester, 'BM-BBBBB-22222');
    expect(find.text('Öncesi ve Sonrası'), findsOneWidget);
    expect(find.text('Öncesi'), findsNWidgets(2));
    final Offset before = tester.getTopLeft(find.text('Öncesi').first);
    final Offset after = tester.getTopLeft(find.text('Sonrası'));
    expect(after.dy, before.dy);
    expect(after.dx, greaterThan(before.dx));

    expect(find.byTooltip('Büyüt'), findsNWidgets(2));
    await tester.tap(find.textContaining('Fotoğraf yüklenemedi.'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Büyüt'), findsNWidgets(3));

    // Kendiliğinden yenilenen sayfa fotoğrafları yeniden indirmez.
    final int count = api.photoRequests.length;
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(api.photoRequests, hasLength(count));

    await tester.tap(find.byTooltip('Büyüt').first);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('çözülen talep bir kez puanlanır', (tester) async {
    final _FakeApi api = _FakeApi()
      ..add('BM-BBBBB-22222', status: 'cozuldu', canRate: true);
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await track(tester, 'BM-BBBBB-22222');
    final Finder send = find.widgetWithText(FilledButton, 'Puanı Gönder');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);

    await tester.tap(find.byTooltip('4 yıldız'));
    await tester.pumpAndSettle();
    api.isOffline = true;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Sunucuya ulaşılamadı.'), findsWidgets);
    expect(find.byIcon(Icons.star), findsNWidgets(4));

    api.isOffline = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(api.requests['BM-BBBBB-22222']!['rating'], 4);
    expect(find.textContaining('teşekkür ederiz'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNWidgets(4));
    expect(send, findsNothing);
  });

  testWidgets('sonuçlanmamış talepte puan ve sonrası görünmez', (tester) async {
    final _FakeApi api = _FakeApi()..add('BM-BBBBB-22222', photos: ['f1']);
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await track(tester, 'BM-BBBBB-22222');
    expect(find.text('Gönderdiğiniz Fotoğraflar'), findsOneWidget);
    expect(find.text('Sonrası'), findsNothing);
    expect(find.text('Değerlendirme'), findsNothing);
  });

  test('giriş yapan vatandaş talebini ve fotoğrafını hesabıyla ister',
      () async {
    final _FakeApi api = _FakeApi()..add('BM-BBBBB-22222', photos: ['f1']);
    final AccountSession account =
        AccountSession(api: api, tokenStore: MemoryTokenStore('r0'));
    final ApiWhiteDeskRepository repository =
        ApiWhiteDeskRepository(api, account: account);
    await repository.track('BM-BBBBB-22222', remember: false);
    expect(api.lastToken, 'a1');
    await repository.fetchPhoto('BM-BBBBB-22222', 'f1');
    expect(
      api.photoRequests.single,
      ('/api/requests/BM-BBBBB-22222/photos/f1', 'a1'),
    );
  });

  testWidgets('sekme hatları ve talepleri, detay yanıtı gösterir', (
    tester,
  ) async {
    await openTab(tester);
    expect(find.text('153'), findsOneWidget);
    expect(find.text('185'), findsOneWidget);
    expect(find.byType(RequestTile), findsNWidgets(2));

    await tapText(tester, 'Aydınlatma');
    expect(find.text('Talep Detayı'), findsOneWidget);
    expect(find.text('Ekibimiz yönlendirildi.'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
  });

  testWidgets('boş veya hatalı form gönderilmez', (tester) async {
    final _FakeApi api = _FakeApi();
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await tapText(tester, 'Yeni Talep Oluştur');
    await enter(tester, 'description', 'kısa');
    await enter(tester, 'phone', '12345');
    await tapText(tester, 'Talebi Gönder');
    expect(find.text('Konu seçin.'), findsOneWidget);
    expect(find.text('Mahalle seçin.'), findsOneWidget);
    expect(find.text('En az 10 karakter yazın.'), findsOneWidget);
    expect(find.text('Geçerli bir telefon numarası girin.'), findsOneWidget);

    // Listede olmayan mahallede konum tarifi zorunludur.
    await select<String>(tester, 'Diğer');
    await tapText(tester, 'Talebi Gönder');
    expect(
      find.text('İlçe, mahalle veya yakın bir nokta yazın.'),
      findsOneWidget,
    );
    expect(api.submitted, isEmpty);
  });

  testWidgets('fotoğraflı talep gönderilir, kodu gösterilir ve saklanır', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi();
    final Uint8List video = Uint8List.fromList([1, 2, 3]);
    final _FakePicker picker = _FakePicker(
      photos: [
        [_photo, _photo],
        [_photo],
      ],
      video: XFile.fromData(video),
    );
    await openTab(
      tester,
      repository: ApiWhiteDeskRepository(api),
      picker: picker,
    );
    await fillForm(tester);
    await tapText(tester, 'Galeri');
    await tester.tap(find.byTooltip('1. fotoğrafı kaldır'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Kamera');
    expect(picker.asked, [(ImageSource.gallery, 5), (ImageSource.camera, 4)]);
    await tapText(tester, 'Video çek');
    await tester.tap(find.byTooltip('Videoyu kaldır'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Video seç');
    expect(find.text('Video eklendi'), findsOneWidget);
    await tapText(tester, 'Talebi Gönder');

    final FormBody form = api.submitted.single;
    expect(form.fields, {
      'category': 'cleaning',
      'neighborhood': 'Örnek Mahallesi',
      'locationNote': '',
      'description': 'Çöp konteyneri dolu.',
      'fullName': '',
      'phone': '05000000001',
    });
    expect(
      [for (final file in form.files) (file.field, file.length)],
      [('photos', _photo.length), ('photos', _photo.length), ('video', 3)],
    );
    expect(await form.files.last.openRead().expand((e) => e).toList(), video);
    expect(find.text('BM-AAAAA-22222'), findsOneWidget);
    expect(find.textContaining('Talebiniz alındı.'), findsOneWidget);

    // Form geçmişte kalmaz; Geri doğrudan sekmeye döner.
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestTile), findsOneWidget);

    // Yeniden açılan uygulama talebi saklanan koddan bulur.
    await tester.pumpWidget(const SizedBox());
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    expect(find.byType(RequestTile), findsOneWidget);
  });

  testWidgets('en fazla 5 fotoğraf eklenir, büyük video alınmaz', (
    tester,
  ) async {
    final _FakePicker picker = _FakePicker(
      photos: [
        [_photo, _photo, _photo],
        // Sınırı uygulamayan cihaz.
        [_photo, _photo, _photo],
      ],
      video: _HugeVideo(),
    );
    await openTab(tester, picker: picker);
    await tapText(tester, 'Yeni Talep Oluştur');
    await tapText(tester, 'Galeri');
    await tapText(tester, 'Galeri');
    expect(picker.asked.last, (ImageSource.gallery, 2));
    expect(find.byTooltip('5. fotoğrafı kaldır'), findsOneWidget);
    expect(find.byTooltip('6. fotoğrafı kaldır'), findsNothing);
    expect(find.textContaining('Fazlası alınmadı.'), findsOneWidget);
    expect(find.text('Galeri'), findsNothing);

    await tapText(tester, 'Video seç');
    expect(find.textContaining('en fazla 100 MB'), findsOneWidget);
    expect(find.text('Video eklendi'), findsNothing);
  });

  testWidgets('gönderim başarısızsa form korunur', (tester) async {
    final _FakeApi api = _FakeApi();
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await fillForm(tester);
    api.isOffline = true;
    await tapText(tester, 'Talebi Gönder');
    expect(find.text('Sunucuya ulaşılamadı.'), findsOneWidget);
    expect(find.text('Çöp konteyneri dolu.'), findsOneWidget);
    expect(find.text('Talebi Gönder'), findsOneWidget);
  });

  testWidgets('kamera açılamazsa galeri önerilir', (tester) async {
    await openTab(tester, picker: _FakePicker());
    await tapText(tester, 'Yeni Talep Oluştur');
    await tapText(tester, 'Kamera');
    expect(find.textContaining('Kamera açılamadı.'), findsOneWidget);
    await tapText(tester, 'Video seç');
    expect(find.text('Video eklenemedi.'), findsOneWidget);
  });

  testWidgets('kodla sorgulanan talebin durumu kendiliğinden yenilenir', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi()..add('BM-BBBBB-22222');
    await openTab(tester, repository: ApiWhiteDeskRepository(api));
    await tapText(tester, 'Sorgula');
    expect(find.text('Takip kodunu yazın.'), findsOneWidget);
    await track(tester, 'BM-YOK');
    expect(find.text('Bu koda ait talep bulunamadı.'), findsOneWidget);

    await track(tester, ' BM-BBBBB-22222 ');
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    api.add('BM-BBBBB-22222', status: 'reddedildi', reply: 'Yetkimiz dışında.');
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Reddedildi'), findsOneWidget);
    expect(find.text('Çözüldü'), findsNothing);
    expect(find.text('Yetkimiz dışında.'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RequestTile, 'Reddedildi'), findsOneWidget);
  });

  test('silinmiş talep listeyi bozmaz, bağlantı hatası gizlenmez', () async {
    SharedPreferences.setMockInitialValues({
      'white_desk_tracking_codes': ['BM-BBBBB-22222', 'BM-SSSSS-22222'],
    });
    final _FakeApi api = _FakeApi()..add('BM-BBBBB-22222');
    final ApiWhiteDeskRepository repository = ApiWhiteDeskRepository(api);
    expect(await repository.fetchRequests(), hasLength(1));
    api.isOffline = true;
    await expectLater(repository.fetchRequests(), throwsA(isA<ApiException>()));
  });
}
