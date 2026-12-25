import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:agri_panel/app/app.dart';
import 'package:agri_panel/features/auth/auth_session.dart';
import 'package:agri_panel/features/bus_routes/departure_times.dart';
import 'package:agri_panel/platform/platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryStore implements TokenStore {
  _MemoryStore([this.token]);

  String? token;

  @override
  bool get usesCookie => false;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> clear() async => token = null;
}

/// API'nin panelin kullandığı kısmını taklit eder.
class _FakeServer {
  List<String> roles = ['Basin'];
  bool isOffline = false;
  int refreshCount = 0;
  int _version = 0;
  String _accessToken = '';
  String refreshToken = 'r0';
  bool mustChangePassword = false;
  final List<Map<String, dynamic>> users = [];
  final List<Map<String, dynamic>> items = [];
  final List<Uint8List> uploads = [];

  /// Nöbet günleri; anahtar tarihtir.
  final Map<String, Map<String, dynamic>> duties = {};

  /// Beyaz Masa talepleri; fotoğrafı `/photo` ucundan döner.
  final List<Map<String, dynamic>> requests = [];
  final List<Map<String, String>> requestQueries = [];

  /// Otobüs hatları; liste ucu durak ve sefer sayılarını hesaplar.
  final List<Map<String, dynamic>> busRoutes = [];

  /// Başvuru rehberleri.
  final List<Map<String, dynamic>> guides = [];

  void expireAccessToken() => _accessToken = 'expired';

  Future<http.Response> _handle(http.Request request) async {
    if (isOffline) throw http.ClientException('offline');
    final String path = request.url.path;
    if (path == '/api/admin/images') {
      uploads.add(request.bodyBytes);
      return _json({'imageUrl': '/uploads/${uploads.length}.jpg'});
    }
    final dynamic body = request.body.isEmpty ? null : jsonDecode(request.body);

    if (path == '/api/auth/login') {
      return body['password'] == 'dogru'
          ? _tokens()
          : _json({'detail': 'E-posta veya şifre hatalı.'}, 401);
    }
    if (path == '/api/auth/refresh') {
      refreshCount++;
      return body['refreshToken'] == refreshToken ? _tokens() : _json({}, 401);
    }
    if (path == '/api/auth/logout') return http.Response('', 204);
    if (request.headers['Authorization'] != 'Bearer $_accessToken') {
      return http.Response('', 401);
    }

    if (path == '/api/auth/me') return _json(_me);
    if (path == '/api/auth/change-password') {
      if (body['currentPassword'] != 'dogru') {
        return _json(
          {
            'errors': {
              '': ['Mevcut şifre hatalı.'],
            },
          },
          400,
        );
      }
      mustChangePassword = false;
      return _tokens();
    }
    if (path.endsWith('/reset-password')) {
      return _json({'temporaryPassword': 'Yeni-Gec1-Sif2'});
    }
    if (path.startsWith('/api/admin/users')) return _users(request, body);

    if (path.startsWith('/api/admin/requests')) return _requests(request, body);

    if (path.startsWith('/api/admin/bus-routes')) {
      return _busRoutes(request, body);
    }

    if (path.startsWith('/api/admin/application-guides')) {
      return _guides(request, body);
    }

    if (path == '/api/admin/duty-days') {
      final Map<String, String> query = request.url.queryParameters;
      return _json([
        for (final MapEntry(key: date, value: day) in duties.entries)
          if (date.compareTo(query['from']!) >= 0 &&
              date.compareTo(query['to']!) <= 0)
            {'date': date, ...day},
      ]);
    }
    if (path.startsWith('/api/admin/duty-days/')) {
      duties[request.url.pathSegments.last] = body as Map<String, dynamic>;
      return http.Response('', 204);
    }

    final String? id = request.url.pathSegments.length > 3
        ? request.url.pathSegments[3]
        : null;
    switch (request.method) {
      case 'POST':
        items.add(_stored('${items.length + 1}', body as Map<String, dynamic>));
        return _json(items.last, 201);
      case 'PUT':
        final int index = items.indexWhere((item) => item['id'] == id);
        items[index] = _stored(id!, body as Map<String, dynamic>);
        return _json(items[index]);
      case 'DELETE':
        items.removeWhere((item) => item['id'] == id);
        return http.Response('', 204);
      default:
        return _json(
          id == null ? items : items.firstWhere((item) => item['id'] == id),
        );
    }
  }

  http.Response _busRoutes(http.Request request, dynamic body) {
    final String id = request.url.pathSegments.last;
    if (request.method == 'POST') {
      busRoutes.add({
        ...body as Map<String, dynamic>,
        'id': 'h${busRoutes.length + 1}',
      });
      return _json(busRoutes.last, 201);
    }
    if (id == 'bus-routes') {
      return _json([
        for (final route in busRoutes)
          {
            ...route,
            'stopCount': (route['stops'] as List<dynamic>).length,
            'departureCount': [
              for (final dynamic schedule
                  in route['schedules'] as List<dynamic>)
                ...schedule['departures'] as List<dynamic>,
            ].length,
          },
      ]);
    }
    if (request.method == 'DELETE') {
      busRoutes.removeWhere((route) => route['id'] == id);
      return http.Response('', 204);
    }
    final Map<String, dynamic> route =
        busRoutes.firstWhere((route) => route['id'] == id);
    if (request.method == 'PUT') route.addAll(body as Map<String, dynamic>);
    return _json(route);
  }

  http.Response _guides(http.Request request, dynamic body) {
    final String id = request.url.pathSegments.last;
    if (request.method == 'POST') {
      guides.add(
        _stored('g${guides.length + 1}', body as Map<String, dynamic>),
      );
      return _json(guides.last, 201);
    }
    if (id == 'application-guides') return _json(guides);
    if (request.method == 'DELETE') {
      guides.removeWhere((guide) => guide['id'] == id);
      return http.Response('', 204);
    }
    final Map<String, dynamic> guide =
        guides.firstWhere((guide) => guide['id'] == id);
    if (request.method == 'PUT') guide.addAll(body as Map<String, dynamic>);
    return _json(guide);
  }

  http.Response _requests(http.Request request, dynamic body) {
    final List<String> path = request.url.pathSegments;
    if (path.length == 3) {
      final Map<String, String> query = request.url.queryParameters;
      requestQueries.add(query);
      final List<Map<String, dynamic>> matches = [
        for (final item in requests)
          if (query['status'] == null || query['status'] == item['status'])
            item,
      ];
      return _json({
        'items': matches.skip(int.parse(query['skip']!)).take(2).toList(),
        'total': matches.length,
      });
    }
    final Map<String, dynamic> item =
        requests.firstWhere((item) => item['id'] == path[3]);
    if (path.last == 'photo') return http.Response.bytes(_photo, 200);
    if (request.method == 'PUT') item.addAll(body as Map<String, dynamic>);
    return _json(item);
  }

  /// 1×1 PNG.
  static final Uint8List _photo = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  http.Response _users(http.Request request, dynamic body) {
    final String id = request.url.pathSegments.last;
    switch (request.method) {
      case 'POST':
        users.add({
          ...body as Map<String, dynamic>,
          'id': 'u${users.length + 1}',
          'mustChangePassword': true,
        });
        return _json(
          {'user': users.last, 'temporaryPassword': 'Gec1-Sif2-Abc3'},
          201,
        );
      case 'PUT':
        final Map<String, dynamic> user =
            users.firstWhere((user) => user['id'] == id);
        user.addAll(body as Map<String, dynamic>);
        return _json(user);
      default:
        return _json(
          id == 'users' ? users : users.firstWhere((user) => user['id'] == id),
        );
    }
  }

  Map<String, dynamic> get _me => {
        'id': '1',
        'email': 'basin@agri.test',
        'fullName': 'Basın Birimi',
        'roles': roles,
        'mustChangePassword': mustChangePassword,
      };

  Map<String, dynamic> _stored(String id, Map<String, dynamic> body) => {
        ...body,
        'id': id,
        'publishedAt':
            body['isPublished'] == true ? '2026-12-20T10:00:00Z' : null,
        'updatedAt': '2026-12-20T10:00:00Z',
      };

  http.Response _tokens() {
    _version++;
    _accessToken = 'a$_version';
    refreshToken = 'r$_version';
    return _json({
      'accessToken': _accessToken,
      'refreshToken': refreshToken,
      'user': _me,
    });
  }

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  AuthSession session(TokenStore store) => AuthSession(
        api: ApiClient(
          baseUrl: Uri.parse('http://api.test'),
          httpClient: MockClient(_handle),
        ),
        tokenStore: store,
      );
}

void main() {
  late _FakeServer server;
  setUp(() => server = _FakeServer());

  group('Oturum', () {
    test('süresi dolan token eşzamanlı isteklerde bir kez yenilenir', () async {
      final _MemoryStore store = _MemoryStore();
      final AuthSession session = server.session(store);
      await session.login('basin@agri.test', 'dogru');
      server.expireAccessToken();

      await Future.wait([
        for (int i = 0; i < 3; i++)
          session.send('GET', '/api/admin/announcements'),
      ]);

      expect(server.refreshCount, 1);
      expect(store.token, server.refreshToken);
    });

    test('yenilenemeyen oturum kapanır', () async {
      final _MemoryStore store = _MemoryStore('gecersiz');
      final AuthSession session = server.session(store);
      await session.restore();
      expect(session.status, AuthStatus.signedOut);
      expect(store.token, isNull);
    });

    test('sunucuya ulaşılamazsa saklı oturum silinmez', () async {
      final _MemoryStore store = _MemoryStore('r0');
      final AuthSession session = server.session(store);
      server.isOffline = true;
      await session.restore();
      expect(session.status, AuthStatus.unreachable);
      expect(store.token, 'r0');

      server.isOffline = false;
      await session.restore();
      expect(session.status, AuthStatus.signedIn);
    });

    test('sunucuda kapatılamayan oturum açık kalır', () async {
      final AuthSession session = server.session(_MemoryStore());
      await session.login('basin@agri.test', 'dogru');
      server.isOffline = true;
      await expectLater(session.logout(), throwsA(isA<ApiException>()));
      expect(session.status, AuthStatus.signedIn);
    });
  });

  Future<void> pumpPanel(
    WidgetTester tester, {
    String? token,
    Uint8List? image,
    Size size = const Size(400, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PanelApp(
        session: server.session(_MemoryStore(token)),
        pickImage: () async => image,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('giriş yapılır, duyuru eklenir, düzenlenir ve silinir', (
    tester,
  ) async {
    await pumpPanel(tester);
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'basin@agri.test');
    await tester.enterText(fields.at(1), 'yanlis');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);

    await tester.enterText(fields.at(1), 'dogru');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz duyuru yok'), findsOneWidget);

    await tester.tap(find.text('Yeni duyuru'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(2));
    expect(server.items, isEmpty);

    await tester.enterText(fields.at(0), 'Su kesintisi');
    await tester.enterText(fields.at(1), 'Yarın su yok');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Altyapı').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Taslak · '), findsOneWidget);
    expect(server.items.single['category'], 'infrastructure');

    await tester.tap(find.text('Su kesintisi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Yayında · 20 Aralık 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(server.items, isEmpty);
    expect(find.textContaining('Henüz duyuru yok'), findsOneWidget);
  });

  testWidgets('menüden haberlere geçilir, görselli haber kaydedilir', (
    tester,
  ) async {
    // 1x1 PNG.
    final Uint8List image = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
      'hgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await pumpPanel(tester, token: 'r0', image: image);
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haberler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeni haber'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Park açıldı');
    await tester.enterText(fields.at(1), 'Özet');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Park & Çevre').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Görsel seç'));
    await tester.tap(find.text('Görsel seç'));
    await tester.pumpAndSettle();
    expect(find.text('Görseli kaldır'), findsOneWidget);
    expect(server.uploads, isEmpty, reason: 'kaydedene kadar yüklenmez');

    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(server.uploads.single, image);
    expect(server.items.single['imageUrl'], '/uploads/1.jpg');
    expect(server.items.single['category'], 'parks');
    expect(find.textContaining('Taslak · '), findsOneWidget);
  });

  testWidgets('etkinlik zamanı ve yeriyle kaydedilir', (tester) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
    await tester.tap(find.text('Etkinlikler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeni etkinlik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Başlangıç zamanını seçin.'), findsOneWidget);
    expect(server.items, isEmpty);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Kış konseri');
    await tester.enterText(fields.at(1), 'Meydan');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konser').last);
    await tester.pumpAndSettle();

    // Seçicilerin önerdiği yarın 14:00 ve iki saat sonrası onaylanır.
    for (final String label in ['Başlangıç', 'Bitiş (isteğe bağlı)']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(TextButton, 'Tamam'));
        await tester.pumpAndSettle();
      }
    }
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final Map<String, dynamic> saved = server.items.single;
    expect(saved['category'], 'concert');
    expect(saved['venue'], 'Meydan');
    expect(saved['startsAt'], endsWith('T11:00:00.000Z'));
    expect(saved['endsAt'], endsWith('T13:00:00.000Z'));
    expect(saved.containsKey('summary'), isFalse);
    expect(find.textContaining('14:00 – 16:00'), findsOneWidget);

    await tester.tap(find.text('Kış konseri'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bitiş (isteğe bağlı): temizle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(server.items.single['endsAt'], isNull);
  });

  testWidgets('ihale resmi bağlantısıyla kaydedilir', (tester) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
    await tester.tap(find.text('İhaleler'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz ihale yok'), findsOneWidget);
    await tester.tap(find.text('Yeni ihale'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori'), findsNothing);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Kömür alımı');
    await tester.enterText(fields.at(1), 'E-1');
    await tester.enterText(fields.at(2), 'www.agri.bel.tr/ihale/6');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ile başlayan bir web'), findsOneWidget);
    expect(server.items, isEmpty);

    await tester.enterText(fields.at(2), 'https://www.agri.bel.tr/ihale/6');
    await tester.tap(find.text('İhale tarihi (isteğe bağlı)'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.widgetWithText(TextButton, 'Tamam'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final Map<String, dynamic> saved = server.items.single;
    expect(saved['officialUrl'], 'https://www.agri.bel.tr/ihale/6');
    expect(saved['number'], 'E-1');
    expect(saved['tenderAt'], endsWith('T11:00:00.000Z'));
    expect(saved.containsKey('category'), isFalse);
    expect(find.textContaining('İhale: '), findsOneWidget);

    await tester.tap(find.text('Kömür alımı'));
    await tester.pumpAndSettle();
    expect(find.text('https://www.agri.bel.tr/ihale/6'), findsOneWidget);
  });

  testWidgets('geniş ekranda yan çubuk görünür, liste üstten başlar', (
    tester,
  ) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 800));
    expect(find.byType(DrawerButton), findsNothing);
    await tester.tap(find.text('Haberler'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni haber'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(TextField)).dy, lessThan(100));
  });

  testWidgets('kaydedilmemiş değişiklikte çıkış onay ister', (tester) async {
    await pumpPanel(tester, token: 'r0');
    await tester.tap(find.text('Yeni duyuru'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Yarım');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Kaydetmeden çık'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz duyuru yok'), findsOneWidget);
  });

  testWidgets('yetkisiz rol bölümleri göremez, çıkış yapabilir', (
    tester,
  ) async {
    server.roles = ['Baska'];
    await pumpPanel(tester, token: 'r0');
    expect(find.textContaining('yetkisi yok'), findsOneWidget);
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('geçici şifre değiştirilmeden panel açılmaz', (tester) async {
    server.mustChangePassword = true;
    await pumpPanel(tester, token: 'r0');
    expect(find.textContaining('Geçici şifreyle giriş'), findsOneWidget);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'yanlis');
    await tester.enterText(fields.at(1), 'Yeni-Sifre-1');
    await tester.enterText(fields.at(2), 'Baska-Sifre-1');
    await tap(tester, find.text('Şifreyi değiştir'));
    expect(find.text('Şifreler aynı değil.'), findsOneWidget);

    await tester.enterText(fields.at(2), 'Yeni-Sifre-1');
    await tap(tester, find.text('Şifreyi değiştir'));
    expect(find.text('Mevcut şifre hatalı.'), findsOneWidget);

    await tester.enterText(fields.at(0), 'dogru');
    // Süresi dolmuş token da yenilenip tekrar denenir.
    server.expireAccessToken();
    await tap(tester, find.text('Şifreyi değiştir'));
    expect(find.textContaining('Henüz duyuru yok'), findsOneWidget);
    expect(find.text('Şifreniz değiştirildi.'), findsOneWidget);
  });

  testWidgets('şifre hesap menüsünden değiştirilir', (tester) async {
    await pumpPanel(tester, token: 'r0');
    await tap(tester, find.byTooltip('Hesap'));
    await tap(tester, find.text('Şifre değiştir'));
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'dogru');
    await tester.enterText(fields.at(1), 'Yeni-Sifre-1');
    await tester.enterText(fields.at(2), 'Yeni-Sifre-1');
    await tap(tester, find.text('Şifreyi değiştir'));
    expect(find.text('Duyurular'), findsOneWidget);
  });

  testWidgets('yönetici kullanıcı ekler, pasife alır, şifresini sıfırlar', (
    tester,
  ) async {
    server.roles = ['Yonetici'];
    await pumpPanel(tester, token: 'r0');
    await tap(tester, find.byType(DrawerButton));
    await tap(tester, find.text('Kullanıcılar'));
    await tap(tester, find.text('Yeni kullanıcı'));
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ayşe Yılmaz');
    await tester.enterText(fields.at(1), 'ayse@agri.test');
    await tap(tester, find.text('Kaydet'));
    expect(find.text('En az bir yetki seçin.'), findsOneWidget);
    expect(server.users, isEmpty);

    await tap(tester, find.text('Basın'));
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Gec1-Sif2-Abc3'), findsOneWidget);
    expect(server.users.single['roles'], ['Basin']);
    await tap(tester, find.text('Tamam'));
    expect(find.text('Geçici şifresini değiştirmedi'), findsOneWidget);

    await tap(tester, find.text('Ayşe Yılmaz'));
    await tap(tester, find.text('Şifre sıfırla'));
    await tap(tester, find.text('Sıfırla'));
    expect(find.text('Yeni-Gec1-Sif2'), findsOneWidget);
    await tap(tester, find.text('Tamam'));

    await tap(tester, find.byType(Switch));
    await tap(tester, find.text('Kaydet'));
    expect(server.users.single['isActive'], isFalse);
    expect(find.text('Pasif'), findsOneWidget);
  });

  testWidgets('yönetici kendi yetkisini değiştiremez', (tester) async {
    server.roles = ['Yonetici'];
    server.users.add({...server._me, 'isActive': true});
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    await tap(tester, find.text('Kullanıcılar'));
    await tap(tester, find.text('Basın Birimi'));
    expect(find.textContaining('Kendi yetkinizi'), findsOneWidget);
    expect(find.text('Şifre sıfırla'), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  testWidgets('basın kullanıcı bölümünü göremez', (tester) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 800));
    expect(find.text('Haberler'), findsOneWidget);
    expect(find.text('Kullanıcılar'), findsNothing);
    final BuildContext context = tester.element(find.text('Haberler'));
    GoRouter.of(context).go('/kullanicilar');
    await tester.pumpAndSettle();
    expect(find.text('Bu bölüm için yetkiniz yok.'), findsOneWidget);
    await tap(tester, find.text('Haberler'));
    expect(find.text('Yeni haber'), findsOneWidget);
  });

  testWidgets('vefat ilanı eklenir, düzenlenir ve silinir', (tester) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
    await tap(tester, find.text('Vefat İlanları'));
    await tap(tester, find.text('Yeni vefat ilanı'));
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(4));
    expect(find.text('Bir vakit seçin.'), findsOneWidget);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Fatma Demir');
    await tester.enterText(fields.at(1), '131');
    await tester.enterText(fields.at(2), 'Fatih Mahallesi');
    await tester.enterText(fields.at(3), 'Ulu Camii');
    await tester.enterText(fields.at(4), 'Şehir Mezarlığı');
    await tap(tester, find.byType(DropdownButtonFormField<FuneralStatus>));
    await tap(tester, find.text('Öğle Namazı').last);
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Yaş en fazla 130 olabilir.'), findsOneWidget);
    expect(server.items, isEmpty);

    await tester.enterText(fields.at(1), '');
    await tap(tester, find.text('Kaydet'));
    expect(server.items.single, containsPair('status', 'noonPrayer'));
    expect(server.items.single, containsPair('age', null));
    expect(server.items.single, containsPair('condolenceAddress', null));
    expect(
      server.items.single['funeralDate'],
      DateFormatter.isoDate(TurkeyTime.now()),
    );
    expect(find.text('Taslak'), findsOneWidget);

    await tap(tester, find.text('Fatma Demir'));
    await tester.enterText(fields.at(1), '71');
    await tap(tester, find.byType(Switch));
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Fatma Demir (71)'), findsOneWidget);
    expect(find.text('Yayında'), findsOneWidget);

    await tap(tester, find.byTooltip('Sil'));
    await tap(tester, find.widgetWithText(FilledButton, 'Sil'));
    expect(server.items, isEmpty);
  });

  testWidgets('eczane kaydedilir ve güne nöbetçi seçilir', (tester) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    await tap(tester, find.text('Eczaneler'));
    expect(find.textContaining('önce eczaneleri kaydedin'), findsOneWidget);

    await tap(tester, find.text('Eczane kayıtları'));
    await tap(tester, find.text('Yeni eczane'));
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Aras Eczanesi');
    await tester.enterText(fields.at(1), 'yok');
    await tester.enterText(fields.at(2), 'Kağızman Caddesi No:18');
    await tap(tester, find.byType(DropdownButtonFormField<District>));
    await tap(tester, find.text('Doğubayazıt').last);
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Geçerli bir telefon numarası girin.'), findsOneWidget);
    expect(server.items, isEmpty);

    await tester.enterText(fields.at(1), '0472 216 00 00');
    await tap(tester, find.text('Kaydet'));
    expect(server.items.single, containsPair('district', 'dogubayazit'));
    expect(find.text('Doğubayazıt · 0472 216 00 00'), findsOneWidget);

    await tap(tester, find.byType(BackButton));
    expect(find.text('Nöbet girilmedi'), findsNWidgets(31));
    final BuildContext context = tester.element(find.text('Eczane kayıtları'));
    GoRouter.of(context).go('/nobetci-eczaneler/gun/2026-12-26');
    await tester.pumpAndSettle();
    expect(find.text('26 Aralık 2026 Cumartesi'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    await tap(tester, find.text('Aras Eczanesi'));
    await tap(tester, find.text('Kaydet ve sonraki güne geç'));
    expect(server.duties, {
      '2026-12-26': {
        'startsAt': '18:00:00',
        'endsAt': '08:00:00',
        'pharmacyIds': ['1'],
      },
    });

    expect(find.text('27 Aralık 2026 Pazar'), findsOneWidget);
    expect(find.text('08:00'), findsNWidgets(2));
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
  });

  testWidgets('kayıtlı nöbet listede ve formda görünür', (tester) async {
    final DateTime day = TurkeyTime.now().add(const Duration(days: 3));
    // Açılıştaki duyuru listesi aynı kayıtları okumasın diye sonradan eklenir.
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    server.items.add({
      'id': '1',
      'name': 'Aras Eczanesi',
      'district': 'merkez',
      'phone': '0472 216 00 00',
      'address': 'Adres',
    });
    server.duties[DateFormatter.isoDate(day)] = {
      'startsAt': '19:30:00',
      'endsAt': '08:30:00',
      'pharmacyIds': ['1'],
    };
    await tap(tester, find.text('Eczaneler'));
    await tap(tester, find.text('19:30 – 08:30 · Aras Eczanesi'));
    expect(find.text('19:30'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tap(tester, find.text('Aras Eczanesi'));
    await tap(tester, find.text('Kaydet'));
    expect(server.duties.values.single['pharmacyIds'], isEmpty);
    expect(find.textContaining('boş bırakıldı'), findsOneWidget);
  });

  group('Beyaz Masa', () {
    Map<String, dynamic> request(int no, {bool hasPhoto = false}) => {
          'id': 't$no',
          'trackingCode': 'BM-22222-2222$no',
          'category': 'lighting',
          'description': 'Lamba $no yanmıyor',
          'neighborhood': 'Abide Mahallesi',
          'locationNote': null,
          'fullName': 'Deneme Kişi',
          'phone': '05000000001',
          'hasPhoto': hasPhoto,
          'status': 'alindi',
          'reply': null,
          'createdAt': '2026-12-20T10:00:00Z',
          'updatedAt': '2026-12-20T10:00:00Z',
        };

    testWidgets('görevli yalnızca talepleri görür ve yanıtlar', (tester) async {
      server.roles = ['BeyazMasa'];
      server.requests.addAll([request(1, hasPhoto: true), request(2)]);
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));

      // Giriş, görevlinin tek bölümünü açar.
      expect(find.text('2 talep'), findsOneWidget);
      expect(find.text('Duyurular'), findsNothing);
      expect(find.text('Kullanıcılar'), findsNothing);

      await tap(tester, find.text('Lamba 1 yanmıyor'));
      expect(find.text('05000000001'), findsOneWidget);
      expect(find.text('Konum tarifi'), findsNothing);
      // Görsel gerçek zamanda çözülür; o ana kadar yer kaplamaz.
      final Finder photo = find.descendant(
        of: find.byTooltip('Büyüt'),
        matching: find.byType(Image),
      );
      await tester.runAsync(
        () => precacheImage(
          tester.widget<Image>(photo).image,
          tester.element(photo),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, photo);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tap(tester, find.byTooltip('Kapat'));

      await tap(tester, find.widgetWithText(ChoiceChip, 'Reddedildi'));
      await tap(tester, find.text('Kaydet'));
      expect(find.text('Reddedilen talebe gerekçe yazın.'), findsOneWidget);
      expect(server.requests.first['status'], 'alindi');

      await tap(tester, find.widgetWithText(ChoiceChip, 'Çözüldü'));
      await tester.enterText(find.byType(TextFormField), 'Lamba değişti.');
      await tap(tester, find.text('Kaydet'));
      expect(server.requests.first, containsPair('status', 'cozuldu'));
      expect(server.requests.first, containsPair('reply', 'Lamba değişti.'));
      expect(find.text('Talep güncellendi.'), findsOneWidget);

      await tap(tester, find.widgetWithText(ChoiceChip, 'Çözüldü'));
      expect(find.text('1 talep'), findsOneWidget);
      expect(find.text('Lamba 2 yanmıyor'), findsNothing);
    });

    testWidgets('liste sayfa sayfa yüklenir ve aranır', (tester) async {
      server.roles = ['Yonetici'];
      server.requests.addAll([request(1), request(2), request(3)]);
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
      await tap(tester, find.text('Beyaz Masa'));
      expect(find.text('Lamba 3 yanmıyor'), findsNothing);
      await tap(tester, find.text('Daha fazla göster'));
      expect(find.text('Lamba 3 yanmıyor'), findsOneWidget);
      expect(find.text('Daha fazla göster'), findsNothing);

      await tester.enterText(find.byType(TextField), ' lamba ');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(server.requestQueries.last, {'search': 'lamba', 'skip': '0'});
    });

    testWidgets('basın kullanıcısı adresi yazsa da talepleri açamaz', (
      tester,
    ) async {
      server.requests.add(request(1));
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 800));
      GoRouter.of(tester.element(find.text('Haberler'))).go('/beyaz-masa/t1');
      await tester.pumpAndSettle();
      expect(find.text('Bu bölüm için yetkiniz yok.'), findsOneWidget);
      expect(server.requestQueries, isEmpty);
    });
  });

  group('Otobüs hatları', () {
    Future<void> submit(WidgetTester tester, String key, String text) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.enterText(find.byKey(ValueKey(key)), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    testWidgets('hat duraklar ve saatlerle eklenir', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 2600));
      await tap(tester, find.text('Otobüs Hatları'));
      expect(find.textContaining('Henüz hat yok'), findsOneWidget);
      await tap(tester, find.text('Yeni hat'));
      await tap(tester, find.text('Kaydet'));
      expect(find.text('Bu alan zorunludur.'), findsNWidgets(4));

      await tester.enterText(field('Hat numarası'), 'A1');
      await tester.enterText(field('Hat adı'), 'Merkez - Otogar');
      await tester.enterText(field('Başlangıç'), 'Meydan');
      await tester.enterText(field('Bitiş'), 'Otogar');
      for (final String stop in ['Otogar', 'Belediye', 'Meydan']) {
        await submit(tester, 'new-stop', stop);
      }
      tester
          .widget<ReorderableListView>(find.byType(ReorderableListView))
          .onReorder(2, 0);
      await tester.pumpAndSettle();
      expect(find.text('1. Meydan'), findsOneWidget);
      await tap(tester, find.byTooltip('Durağı düzenle').first);
      await tester.enterText(field('Konum (isteğe bağlı)'), '39.72');
      await tap(tester, find.text('Tamam'));
      expect(find.textContaining('virgülle ayırarak'), findsOneWidget);
      await tester.enterText(field('Konum (isteğe bağlı)'), '39.72, 43.05');
      await tap(tester, find.text('Tamam'));

      await submit(tester, 'new-departures', '7.00 6:30, 25:00');
      expect(find.text('“25:00” bir saat değil.'), findsOneWidget);
      await submit(tester, 'new-departures', '7.00 6:30, 07:00');
      expect(find.text('Hafta İçi (2)'), findsOneWidget);
      await tap(tester, find.text('Cumartesi (0)'));
      await tap(tester, find.text('Hafta İçi saatlerini kopyala'));
      await tap(tester, find.byTooltip('06:30 seferini kaldır'));

      await tap(tester, find.text('Dönüş'));
      await tap(tester, find.textContaining('ters sırayla kopyala'));
      await tap(tester, find.text('Aralıkla ekle'));
      for (final (int index, String text) in ['08:00', '09:00', '30'].indexed) {
        await tester.enterText(
          find
              .descendant(
                of: find.byType(AlertDialog),
                matching: find.byType(TextField),
              )
              .at(index),
          text,
        );
      }
      await tap(tester, find.text('Ekle'));
      // Kutuda yazılı kalan saat de kaydedilir.
      await tester.enterText(
        find.byKey(const ValueKey('new-departures')),
        '10:00',
      );
      await tap(tester, find.text('Kaydet'));

      final Map<String, dynamic> saved = server.busRoutes.single;
      expect(saved['isActive'], isTrue);
      expect(
        [
          for (final dynamic stop in saved['stops'] as List<dynamic>)
            '${stop['direction']} ${stop['name']} ${stop['latitude']}',
        ],
        [
          'gidis Meydan 39.72',
          'gidis Otogar null',
          'gidis Belediye null',
          'donus Belediye null',
          'donus Otogar null',
          'donus Meydan 39.72',
        ],
      );
      expect(saved['schedules'], [
        {
          'direction': 'gidis',
          'dayType': 'haftaIci',
          'departures': ['06:30:00', '07:00:00'],
        },
        {
          'direction': 'gidis',
          'dayType': 'cumartesi',
          'departures': ['07:00:00'],
        },
        {
          'direction': 'donus',
          'dayType': 'cumartesi',
          'departures': ['08:00:00', '08:30:00', '09:00:00', '10:00:00'],
        },
      ]);
      expect(find.text('6 durak · 7 sefer'), findsOneWidget);
    });

    testWidgets('hat pasife alınır ve silinir', (tester) async {
      server.busRoutes.add({
        'id': 'h1',
        'code': 'A1',
        'name': 'Merkez - Otogar',
        'startPoint': 'Meydan',
        'endPoint': 'Otogar',
        'description': null,
        'isActive': true,
        'sortOrder': 3,
        'stops': <dynamic>[],
        'schedules': <dynamic>[],
      });
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 2600));
      await tap(tester, find.text('Otobüs Hatları'));
      await tap(tester, find.text('A1 · Merkez - Otogar'));
      await tap(tester, find.byType(Switch));
      await tap(tester, find.text('Kaydet'));
      expect(server.busRoutes.single['isActive'], isFalse);
      expect(server.busRoutes.single['sortOrder'], 3);
      expect(find.text('Pasif'), findsOneWidget);

      await tap(tester, find.byTooltip('Sil'));
      await tap(tester, find.widgetWithText(FilledButton, 'Sil'));
      expect(server.busRoutes, isEmpty);
    });

    testWidgets('kısa pencerede menü kaydırılabilir', (tester) async {
      server.roles = ['Yonetici'];
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 500));
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Kullanıcılar'));
      expect(find.text('Yeni kullanıcı'), findsOneWidget);
    });

    test('aralık ilk ve son seferi kapsar, geçersiz girdi reddedilir', () {
      expect(
        DepartureTimes.every(45, '6:30', '08:00'),
        ['06:30', '07:15', '08:00'],
      );
      expect(DepartureTimes.every(0, '06:30', '08:00'), isNull);
      expect(DepartureTimes.every(10, '08:00', '06:30'), isNull);
      expect(DepartureTimes.every(10, 'sabah', '06:30'), isNull);
    });
  });

  group('Başvuru rehberi', () {
    Finder field(String label) => find.widgetWithText(TextFormField, label);

    Future<void> addSection(
      WidgetTester tester,
      String title,
      String body,
    ) async {
      await tap(tester, find.text('Başlık ekle'));
      await tester.enterText(field('Başlık'), title);
      await tester.enterText(field('Metin'), body);
      await tap(tester, find.text('Tamam'));
    }

    testWidgets('rehber başlıklarıyla eklenir ve yayınlanır', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 2000));
      await tap(tester, find.text('Başvuru Rehberi'));
      expect(find.textContaining('Henüz rehber yok'), findsOneWidget);
      await tap(tester, find.text('Yeni rehber'));

      await tester.enterText(
        field('Online işlem bağlantısı (isteğe bağlı)'),
        'agri.bel.tr',
      );
      await tap(tester, find.text('Kaydet'));
      expect(find.text('Bu alan zorunludur.'), findsOneWidget);
      expect(find.textContaining('https:// ile başlamalıdır'), findsOneWidget);

      await tester.enterText(field('Rehber adı'), 'Nikah İşlemleri');
      await tester.enterText(
        field('Online işlem bağlantısı (isteğe bağlı)'),
        'https://ornek.test/nikah',
      );
      await tap(tester, find.byType(Switch));
      await tap(tester, find.text('Kaydet'));
      expect(find.textContaining('en az bir başlık ekleyin'), findsOneWidget);
      expect(server.guides, isEmpty);

      await tap(tester, find.text('Başlık ekle'));
      await tap(tester, find.text('Tamam'));
      expect(find.text('Bu alan zorunludur.'), findsNWidgets(2));
      await tap(tester, find.text('Vazgeç'));

      await addSection(tester, 'Başvuru', 'Birlikte başvurulur.');
      await addSection(tester, 'Belgeler', '- Kimlik\n- Fotoğraf');
      tester
          .widget<ReorderableListView>(find.byType(ReorderableListView))
          .onReorder(1, 0);
      await tester.pumpAndSettle();
      expect(find.text('Kimlik · Fotoğraf'), findsOneWidget);
      await tap(tester, find.text('Kaydet'));

      final Map<String, dynamic> saved = server.guides.single;
      expect(saved['title'], 'Nikah İşlemleri');
      expect(saved['onlineUrl'], 'https://ornek.test/nikah');
      expect(saved['isPublished'], isTrue);
      expect(saved['sections'], [
        {'title': 'Belgeler', 'body': '- Kimlik\n- Fotoğraf'},
        {'title': 'Başvuru', 'body': 'Birlikte başvurulur.'},
      ]);
      expect(find.text('Yayında'), findsOneWidget);
      expect(find.textContaining('2 başlık'), findsOneWidget);
    });

    testWidgets('taslak düzenlenir ve silinir', (tester) async {
      server.guides.add({
        'id': 'g1',
        'title': 'Su Abonelik',
        'summary': 'Yeni abonelik',
        'phone': '185',
        'onlineUrl': null,
        'sortOrder': 4,
        'isPublished': false,
        'updatedAt': '2026-12-20T10:00:00Z',
        'sections': [
          {'title': 'Belgeler', 'body': '- Tapu'},
          {'title': 'Eski', 'body': 'Silinecek'},
        ],
      });
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 2000));
      await tap(tester, find.text('Başvuru Rehberi'));
      expect(find.text('Taslak'), findsOneWidget);
      await tap(tester, find.text('Su Abonelik'));

      await tap(tester, find.byTooltip('Başlığı kaldır').last);
      await tap(tester, find.text('1. Belgeler'));
      await tester.enterText(field('Metin'), '- Tapu\n- Kimlik');
      await tap(tester, find.text('Tamam'));
      await tap(tester, find.text('Kaydet'));
      final Map<String, dynamic> saved = server.guides.single;
      expect(saved['sections'], [
        {'title': 'Belgeler', 'body': '- Tapu\n- Kimlik'},
      ]);
      expect(saved['phone'], '185');
      expect(saved['sortOrder'], 4);
      expect(saved['isPublished'], isFalse);

      await tap(tester, find.byTooltip('Sil'));
      await tap(tester, find.widgetWithText(FilledButton, 'Sil'));
      expect(server.guides, isEmpty);
    });
  });
}
