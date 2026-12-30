import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:agri_panel/app/app.dart';
import 'package:agri_panel/app/panel_theme.dart';
import 'package:agri_panel/app/theme_mode_controller.dart';
import 'package:agri_panel/features/auth/auth_session.dart';
import 'package:agri_panel/features/bus_routes/departure_times.dart';
import 'package:agri_panel/platform/platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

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

class _MemoryThemeStore implements ThemeModeStore {
  String? value;

  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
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

  /// Excel yüklemesinin yanıtı ve gelen istekler (`save` değeriyle).
  Map<String, dynamic> dutyImport = {};
  final List<(String?, List<int>)> dutyImports = [];

  /// Beyaz Masa talepleri; fotoğrafları `/photos/` altından döner.
  final List<Map<String, dynamic>> requests = [];
  final List<Map<String, String>> requestQueries = [];
  final List<Map<String, String>> requestForms = [];

  /// Otobüs hatları; liste ucu durak ve sefer sayılarını hesaplar.
  final List<Map<String, dynamic>> busRoutes = [];

  /// Başvuru rehberleri.
  final List<Map<String, dynamic>> guides = [];

  /// Mahalle durumu uçlarına giden yazma istekleri.
  final List<Map<String, dynamic>> roadSaves = [];

  /// Su kesintisi ve kış uyarıları.
  final List<Map<String, dynamic>> notices = [];

  /// İşlem kayıtları, en yeni önce; sayfa başına iki kayıt döner.
  final List<Map<String, dynamic>> auditLogs = [];
  final List<Map<String, String>> auditQueries = [];

  /// Bildirim geçmişi, en yeni önce; sayfa başına iki kayıt döner.
  final List<Map<String, dynamic>> notifications = [];

  /// Ana sayfa; yetkisiz bölümler API'deki gibi `null` olmalıdır.
  Map<String, dynamic> dashboard = {
    'content': {
      'drafts': <Map<String, dynamic>>[],
      'upcomingEvents': 0,
      'missingDuties': <String>[],
    },
    'requests': null,
    'recentLogs': null,
  };

  void expireAccessToken() => _accessToken = 'expired';

  Future<http.Response> _handle(http.Request request) async {
    if (isOffline) throw http.ClientException('offline');
    final String path = request.url.path;
    if (path == '/api/admin/images') {
      uploads.add(request.bodyBytes);
      return _json({'imageUrl': '/uploads/${uploads.length}.jpg'});
    }
    if (path == '/api/admin/duty-days/import') {
      dutyImports.add((request.url.queryParameters['save'], request.bodyBytes));
      return _json(dutyImport);
    }
    if (request.method == 'PUT' && path.startsWith('/api/admin/requests/')) {
      return _saveRequest(request);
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

    if (path == '/api/admin/dashboard') return _json(dashboard);

    if (path == '/api/admin/audit-logs') {
      final Map<String, String> query = request.url.queryParameters;
      auditQueries.add(query);
      final int before = int.parse(query['before'] ?? '999');
      final List<Map<String, dynamic>> matches = [
        for (final log in auditLogs)
          if ((log['id'] as int) < before &&
              (query['module'] ?? log['module']) == log['module'])
            log,
      ];
      return _json({
        'items': matches.take(2).toList(),
        'hasMore': matches.length > 2,
      });
    }

    if (path == '/api/admin/notifications') {
      if (request.method == 'POST') {
        notifications.insert(0, {
          ...body as Map<String, dynamic>,
          'id': notifications.length + 1,
          'createdAt': '2026-12-20T21:30:00Z',
          'sentBy': 'Basın Birimi',
          'isPersonal': false,
        });
        return _json(notifications.first);
      }
      final Map<String, String> query = request.url.queryParameters;
      final int before = int.parse(query['before'] ?? '999');
      final List<Map<String, dynamic>> matches = [
        for (final item in notifications)
          if ((item['id'] as int) < before &&
              (query['category'] ?? item['category']) == item['category'])
            item,
      ];
      return _json({
        'items': matches.take(2).toList(),
        'hasMore': matches.length > 2,
      });
    }

    if (path.startsWith('/api/admin/requests')) return _requests(request, body);

    if (path.startsWith('/api/admin/neighborhoods')) {
      return _neighborhoods(request, body);
    }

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

  http.Response _neighborhoods(http.Request request, dynamic body) {
    final String id = request.url.pathSegments.last;
    if (id == 'roads') {
      if (request.method == 'PUT') roadSaves.add(body as Map<String, dynamic>);
      return _json([
        for (final String name in ['Fatih Mahallesi', 'Gazi Mahallesi'])
          {
            'neighborhood': name,
            'isExpired': false,
            'road': switch (roadSaves
                .where((save) => (save['neighborhoods'] as List).contains(name))
                .lastOrNull) {
              {'state': final String state, 'note': final Object? note} => {
                  'neighborhood': name,
                  'state': state,
                  'note': note,
                  'updatedAt': '2026-12-20T10:00:00Z',
                  'validUntil': '2026-12-20T22:00:00Z',
                },
              _ => null,
            },
          },
      ]);
    }
    if (request.method == 'DELETE') {
      notices.removeWhere((item) => item['id'] == id);
      return http.Response('', 204);
    }
    if (request.method == 'GET') {
      return _json(
        id == 'notices'
            ? notices
            : notices.firstWhere((item) => item['id'] == id),
      );
    }
    final Map<String, dynamic> saved = {
      ...body as Map<String, dynamic>,
      'id': request.method == 'POST' ? 'n1' : id,
      'visibleUntil': body['endsAt'],
      'updatedAt': '2026-12-20T10:00:00Z',
    };
    notices
      ..removeWhere((item) => item['id'] == saved['id'])
      ..add(saved);
    return _json(saved);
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
    if (path.contains('photos')) return http.Response.bytes(_photo, 200);
    return _json(item);
  }

  http.Response _saveRequest(http.Request request) {
    final Map<String, String> form = {
      for (final RegExpMatch part in RegExp(
        r'name="(\w+)"[^]*?\r\n\r\n([^]*?)\r\n--',
      ).allMatches(latin1.decode(request.bodyBytes)))
        part[1]!: part[2]!,
    };
    requestForms.add(form);
    final Map<String, dynamic> item = requests
        .firstWhere((item) => item['id'] == request.url.pathSegments.last);
    item['status'] = form['status'];
    item['reply'] = utf8.decode(latin1.encode(form['reply']!));
    if (form['removeAfterPhoto'] == 'true') item['afterPhoto'] = null;
    if (form.containsKey('afterPhoto')) item['afterPhoto'] = 'sonrasi';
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
  late _MemoryThemeStore themeStore;
  setUp(() {
    server = _FakeServer();
    themeStore = _MemoryThemeStore();
  });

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

  final List<ImageSource> pickSources = [];
  bool isCameraBroken = false;

  Future<void> pumpPanel(
    WidgetTester tester, {
    String? token,
    Uint8List? image,
    Uint8List? sheet,
    Size size = const Size(400, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ThemeModeController themeMode = ThemeModeController(themeStore);
    await themeMode.load();
    await tester.pumpWidget(
      PanelApp(
        themeMode: themeMode,
        session: server.session(_MemoryStore(token)),
        pickImage: (source) async {
          pickSources.add(source);
          if (isCameraBroken && source == ImageSource.camera) {
            throw Exception('kamera yok');
          }
          return image;
        },
        pickSheet: () async =>
            sheet == null ? null : (name: 'ocak.xlsx', bytes: sheet),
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
    expect(find.text('Bekleyen iş yok'), findsOneWidget);
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duyurular'));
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
    // Sayfa adı üst çubukta değil, sayfanın sol üstündedir.
    expect(find.text('Mobil Uygulama Yönetim Paneli'), findsOneWidget);
    final double titleTop = tester
        .getTopLeft(find.byWidgetPredicate((widget) =>
            widget is Text &&
            widget.data == 'Haberler' &&
            widget.style?.fontSize == 24))
        .dy;
    expect(titleTop, greaterThan(kToolbarHeight));
    final double listTop = tester.getTopLeft(find.byType(TextField)).dy;
    expect(listTop, inExclusiveRange(titleTop, 140));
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
    expect(find.text('Bekleyen iş yok'), findsOneWidget);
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
    expect(find.text('Bekleyen iş yok'), findsOneWidget);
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
    expect(find.text('Ana Sayfa'), findsOneWidget);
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

  Map<String, dynamic> notification(
    int id,
    String title,
    String category,
  ) =>
      {
        'id': id,
        'createdAt': '2026-12-20T21:30:00Z',
        'title': title,
        'message': '$title metni',
        'category': category,
        'target': null,
        'url': null,
        'sentBy': null,
        'isPersonal': category == 'whiteDesk',
      };

  testWidgets('bildirim geçmişi listelenir ve süzülür', (tester) async {
    server.roles = ['Yonetici'];
    server.notifications.addAll([
      notification(4, 'Talebiniz çözüldü', 'whiteDesk'),
      notification(3, 'Yeni park', 'news'),
      notification(2, 'Su kesintisi', 'announcements'),
    ]);
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    await tap(tester, find.text('Bildirimler'));
    expect(find.textContaining('Talep sahibine · Otomatik'), findsOneWidget);
    // Türkiye saatiyle ertesi gündür.
    expect(find.textContaining('21 Aralık 2026'), findsNWidgets(2));
    expect(find.text('Su kesintisi'), findsNothing);
    await tap(tester, find.text('Daha fazla göster'));
    expect(find.text('Su kesintisi'), findsOneWidget);

    await tap(tester, find.widgetWithText(ChoiceChip, 'Haberler'));
    expect(find.text('Yeni park'), findsOneWidget);
    expect(find.text('Talebiniz çözüldü'), findsNothing);
    await tap(tester, find.widgetWithText(ChoiceChip, 'İhaleler'));
    expect(find.text('Bu konuda bildirim yok.'), findsOneWidget);
  });

  testWidgets('basın herkese bildirim gönderir', (tester) async {
    server.items.addAll([
      for (final (id, title, isPublished) in [
        ('1', 'Yayındaki', true),
        ('2', 'Taslaktaki', false),
      ])
        {
          'id': id,
          'title': title,
          'summary': '',
          'category': 'parks',
          'isPublished': isPublished,
          'publishedAt': null,
          'updatedAt': '2026-12-20T09:00:00Z',
        },
    ]);
    await pumpPanel(tester, token: 'r0');
    await tap(tester, find.byType(DrawerButton));
    await tap(tester, find.text('Bildirimler'));
    expect(find.widgetWithText(ChoiceChip, 'Beyaz Masa'), findsNothing);
    await tap(tester, find.text('Yeni bildirim'));
    await tap(tester, find.text('Gönder'));
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(2));
    expect(find.text('Bir kategori seçin.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), ' Yol çalışması ');
    await tester.enterText(find.byType(TextFormField).at(1), 'Yol kapalı.');
    await tap(
      tester,
      find.byType(DropdownButtonFormField<NotificationCategory>),
    );
    expect(find.text('Beyaz Masa'), findsNothing);
    await tap(tester, find.text('Duyurular').last);

    await tap(tester, find.byKey(const ValueKey('target')));
    await tap(tester, find.text('Web adresi').last);
    await tester.enterText(find.byType(TextFormField).at(2), 'agri.bel.tr');
    await tap(tester, find.text('Gönder'));
    expect(find.text('https:// ile başlayan bir adres girin.'), findsOneWidget);

    await tap(tester, find.byKey(const ValueKey('target')));
    await tap(tester, find.text('Haber').last);
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    expect(find.text('Taslaktaki'), findsNothing);
    await tap(tester, find.text('Yayındaki').last);

    await tap(tester, find.text('Gönder'));
    await tap(tester, find.text('Vazgeç'));
    expect(server.notifications, isEmpty);
    await tap(tester, find.text('Gönder'));
    await tap(tester, find.text('Herkese gönder'));
    final Map<String, dynamic> sent = server.notifications.single;
    expect(sent['title'], 'Yol çalışması');
    expect(sent['category'], 'announcements');
    expect(
        [sent['target'], sent['targetId'], sent['url']], ['news', '1', null]);
    expect(find.text('Bildirim gönderildi.'), findsOneWidget);
    expect(find.textContaining('Gönderen: Basın Birimi'), findsOneWidget);
  });

  testWidgets('Beyaz Masa personeli toplu bildirim gönderemez', (
    tester,
  ) async {
    server.roles = ['BeyazMasa'];
    server.dashboard['content'] = null;
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    expect(find.text('Bildirimler'), findsNothing);
    GoRouter.of(tester.element(find.text('Beyaz Masa').first))
        .go('/bildirimler/yeni');
    await tester.pumpAndSettle();
    expect(find.text('Bu bölüm için yetkiniz yok.'), findsOneWidget);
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

  testWidgets('seçilen mahallelerin yol durumu değişir ve kaldırılır', (
    tester,
  ) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
    await tap(tester, find.text('Mahalle Durumu'));
    expect(find.text('Durum girilmemiş'), findsNWidgets(2));
    // Mahalle seçilmeden durum verilemez.
    await tap(tester, find.text('Yol kapalı'));
    expect(server.roadSaves, isEmpty);

    await tap(tester, find.text('Tümünü seç'));
    expect(find.text('2 mahalle seçildi'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Buzlanma var ');
    await tap(tester, find.text('Yol kapalı'));
    expect(server.roadSaves.single, {
      'neighborhoods': ['Fatih Mahallesi', 'Gazi Mahallesi'],
      'state': 'closed',
      'note': 'Buzlanma var',
    });
    expect(
      find.text('Yol kapalı · 20 Aralık 2026 · 13:00 · Buzlanma var'),
      findsNWidgets(2),
    );
    expect(find.text('Tümünü seç'), findsOneWidget);

    await tap(tester, find.text('Gazi Mahallesi'));
    await tap(tester, find.text('Durumu kaldır'));
    expect(server.roadSaves.last['neighborhoods'], ['Gazi Mahallesi']);
    expect(server.roadSaves.last['state'], isNull);
    expect(find.text('Durum girilmemiş'), findsOneWidget);
  });

  testWidgets('su kesintisi eklenir, uyarıya çevrilir ve silinir', (
    tester,
  ) async {
    await pumpPanel(tester, token: 'r0', size: const Size(1280, 1200));
    await tap(tester, find.text('Mahalle Durumu'));
    await tap(tester, find.text('Kesinti ve uyarı'));
    await tap(tester, find.text('Yeni kesinti / uyarı'));
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);
    expect(find.text('Bitiş zamanını seçin.'), findsOneWidget);
    expect(find.text('En az bir mahalle seçin.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Ana hat arızası');
    await tap(tester, find.text('Tahmini bitiş'));
    for (int i = 0; i < 2; i++) {
      await tap(tester, find.widgetWithText(TextButton, 'Tamam'));
    }
    await tap(tester, find.text('Fatih Mahallesi'));
    await tap(tester, find.text('Kaydet'));
    final Map<String, dynamic> saved = server.notices.single;
    expect(saved['kind'], 'waterCut');
    expect(saved['isCityWide'], isFalse);
    expect(saved['neighborhoods'], ['Fatih Mahallesi']);
    expect(
      DateTime.parse(saved['endsAt'] as String)
          .difference(DateTime.parse(saved['startsAt'] as String)),
      const Duration(hours: 4),
    );
    expect(find.text('Su kesintisi · Fatih Mahallesi'), findsOneWidget);
    expect(find.text('Yayında'), findsOneWidget);

    await tap(tester, find.text('Ana hat arızası'));
    await tap(tester, find.text('Kış uyarısı'));
    await tap(tester, find.byType(Switch));
    await tap(tester, find.text('Kaydet'));
    expect(server.notices.single['kind'], 'winter');
    expect(server.notices.single['neighborhoods'], isEmpty);
    expect(find.text('Kış uyarısı · Bütün şehir'), findsOneWidget);

    await tap(tester, find.byTooltip('Sil'));
    await tap(tester, find.widgetWithText(FilledButton, 'Sil'));
    expect(server.notices, isEmpty);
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

  testWidgets('aylık nöbet tablosu önizlenip kaydedilir', (tester) async {
    final Uint8List sheet = Uint8List.fromList([1, 2, 3]);
    server.dutyImport = {
      'month': null,
      'days': <Object>[],
      'missingDates': <Object>[],
      'createdPharmacies': <Object>[],
      'updatedPharmacies': <Object>[],
      'errors': ['3. satır: Tarih boş.'],
    };
    await pumpPanel(
      tester,
      token: 'r0',
      sheet: sheet,
      size: const Size(400, 1600),
    );
    await tap(tester, find.byType(DrawerButton));
    await tap(tester, find.text('Eczaneler'));
    await tap(tester, find.text("Excel'den yükle"));
    await tap(tester, find.text('Excel dosyası seç'));
    expect(find.text('Dosyada 1 hata var'), findsOneWidget);
    expect(find.text('3. satır: Tarih boş.'), findsOneWidget);
    expect(find.textContaining('günü kaydet'), findsNothing);

    server.dutyImport = {
      'month': '2027-01-01',
      'days': [
        {
          'date': '2027-01-01',
          'startsAt': '18:00:00',
          'endsAt': '08:00:00',
          'pharmacies': ['Şifa', 'Deva'],
          'isReplaced': true,
        },
      ],
      'missingDates': ['2027-01-02', '2027-01-03'],
      'createdPharmacies': [
        {
          'id': '1',
          'name': 'Deva',
          'district': 'patnos',
          'phone': '0472 215 00 01',
          'address': 'Cadde',
        },
      ],
      'updatedPharmacies': <Object>[],
      'errors': <Object>[],
    };
    await tap(tester, find.text('Başka dosya seç'));
    expect(find.text('1 günün kayıtlı nöbeti değişecek'), findsOneWidget);
    expect(find.text('Bu günlere dokunulmaz: 2, 3'), findsOneWidget);
    expect(find.textContaining('Deva (Patnos)'), findsOneWidget);
    expect(
      find.text('01 Ocak 2027 Cuma, 18:00 – 08:00: Şifa, Deva'),
      findsOneWidget,
    );
    expect(server.dutyImports.map((item) => item.$1), ['false', 'false']);

    await tap(tester, find.text('1 günü kaydet'));
    expect(server.dutyImports.last.$1, 'true');
    expect(server.dutyImports.last.$2, sheet);
    expect(
      find.text('Ocak 2027 için 1 günün nöbeti kaydedildi.'),
      findsOneWidget,
    );
    expect(find.text('Eczane kayıtları'), findsOneWidget);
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
    Map<String, dynamic> request(int no, {bool hasFiles = false}) => {
          'id': 't$no',
          'trackingCode': 'BM-22222-2222$no',
          'category': 'lighting',
          'description': 'Lamba $no yanmıyor',
          'neighborhood': 'Abide Mahallesi',
          'locationNote': null,
          'fullName': 'Deneme Kişi',
          'phone': '05000000001',
          'hasPhoto': hasFiles,
          'hasVideo': hasFiles,
          'photos': hasFiles ? ['f1', 'f2'] : <String>[],
          'videoUrl': hasFiles ? '/api/requests/video/anahtar' : null,
          'afterPhoto': null,
          'rating': null,
          'status': 'alindi',
          'reply': null,
          'createdAt': '2026-12-20T10:00:00Z',
          'updatedAt': '2026-12-20T10:00:00Z',
        };

    testWidgets('görevli yalnızca talepleri görür ve yanıtlar', (tester) async {
      server.roles = ['BeyazMasa'];
      server.requests.addAll([request(1, hasFiles: true), request(2)]);
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));

      await tap(tester, find.text('Beyaz Masa'));
      expect(find.text('2 talep'), findsOneWidget);
      expect(find.text('Duyurular'), findsNothing);
      expect(find.text('Kullanıcılar'), findsNothing);

      await tap(tester, find.text('Lamba 1 yanmıyor'));
      expect(find.text('05000000001'), findsOneWidget);
      expect(find.text('Konum tarifi'), findsNothing);
      // Görsel gerçek zamanda çözülür; o ana kadar yer kaplamaz.
      expect(find.byTooltip('Büyüt'), findsNWidgets(2));
      expect(find.text('Videoyu izle'), findsOneWidget);
      final Finder photo = find.descendant(
        of: find.byTooltip('Büyüt').first,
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

    testWidgets('çözülen talebe sonrası fotoğrafı eklenir ve kaldırılır', (
      tester,
    ) async {
      server.roles = ['BeyazMasa'];
      server.requests.add({...request(1), 'rating': 4});
      await pumpPanel(
        tester,
        token: 'r0',
        size: const Size(1280, 1600),
        image: _FakeServer._photo,
      );
      Future<void> open() => tap(tester, find.text('Lamba 1 yanmıyor'));

      await tap(tester, find.text('Beyaz Masa'));
      await open();
      expect(find.text('4 / 5'), findsOneWidget);
      expect(find.text('Görsel seç'), findsNothing);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Çözüldü'));
      await tap(tester, find.text('Görsel seç'));
      expect(find.bySemanticsLabel('Seçili görsel'), findsOneWidget);

      // Durum geri alınırsa seçilen fotoğraf gönderilmez.
      await tap(tester, find.widgetWithText(ChoiceChip, 'İnceleniyor'));
      await tap(tester, find.text('Kaydet'));
      expect(server.requestForms.last.keys, isNot(contains('afterPhoto')));

      await open();
      await tap(tester, find.widgetWithText(ChoiceChip, 'Çözüldü'));
      await tap(tester, find.text('Görsel seç'));
      await tap(tester, find.text('Kaydet'));
      expect(
        server.requestForms.last['afterPhoto'],
        latin1.decode(_FakeServer._photo),
      );

      await open();
      expect(find.byTooltip('Büyüt'), findsOneWidget);
      await tap(tester, find.text('Fotoğrafı kaldır'));
      expect(find.byTooltip('Büyüt'), findsNothing);
      await tap(tester, find.text('Kaydet'));
      expect(server.requests.single['afterPhoto'], isNull);
    });

    testWidgets('sonrası fotoğrafı telefonda kamerayla çekilir', (
      tester,
    ) async {
      server.roles = ['BeyazMasa'];
      server.requests.add({...request(1), 'status': 'cozuldu'});
      await pumpPanel(
        tester,
        token: 'r0',
        size: const Size(360, 1800),
        image: _FakeServer._photo,
      );
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/beyaz-masa/t1');
      await tester.pumpAndSettle();

      isCameraBroken = true;
      await tap(tester, find.text('Fotoğraf çek'));
      expect(find.textContaining('Kamera açılamadı.'), findsOneWidget);
      isCameraBroken = false;

      pickSources.clear();
      await tap(tester, find.text('Fotoğraf çek'));
      expect(pickSources, [ImageSource.camera]);
      expect(find.bySemanticsLabel('Seçili görsel'), findsOneWidget);
      await tap(tester, find.text('Kaydet'));
      expect(server.requests.single['afterPhoto'], 'sonrasi');
    });

    testWidgets(
      'bilgisayarda kamera düğmesi görünmez',
      (tester) async {
        server.roles = ['BeyazMasa'];
        server.requests.add({...request(1), 'status': 'cozuldu'});
        await pumpPanel(tester, token: 'r0', size: const Size(1280, 1600));
        await tap(tester, find.text('Beyaz Masa'));
        await tap(tester, find.text('Lamba 1 yanmıyor'));
        expect(find.text('Görsel seç'), findsOneWidget);
        expect(find.text('Fotoğraf çek'), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );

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

  group('Görünüm ve gezinme', () {
    Finder modeItem(String label) =>
        find.widgetWithText(CheckedPopupMenuItem<ThemeMode>, label);
    Brightness brightness(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

    testWidgets('koyu mod seçilir ve sonraki açılışta korunur', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
      expect(brightness(tester), Brightness.light);
      expect(find.byType(PanelLogo), findsOneWidget);

      await tap(tester, find.byTooltip('Görünüm'));
      await tap(tester, modeItem('Koyu mod'));
      expect(brightness(tester), Brightness.dark);
      expect(themeStore.value, 'dark');

      await tester.pumpWidget(const SizedBox());
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
      expect(brightness(tester), Brightness.dark);

      // Cihaz ayarı açık moddadır.
      await tap(tester, find.byTooltip('Görünüm'));
      await tap(tester, modeItem('Cihazın ayarı'));
      expect(brightness(tester), Brightness.light);
    });

    testWidgets('görünüm girişten önce de değişir', (tester) async {
      await pumpPanel(tester);
      expect(find.byType(PanelLogo), findsOneWidget);
      await tap(tester, find.byTooltip('Görünüm'));
      await tap(tester, modeItem('Koyu mod'));
      expect(brightness(tester), Brightness.dark);
    });

    testWidgets('bölümlerden ana sayfaya dönülür', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(360, 800));
      expect(find.byType(BackButton), findsNothing);
      await tap(tester, find.byType(DrawerButton));
      await tap(tester, find.text('Haberler'));
      expect(find.byType(DrawerButton), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text('Bekleyen iş yok'), findsOneWidget);

      // Android'in geri tuşu.
      await tap(tester, find.byType(DrawerButton));
      await tap(tester, find.text('Haberler'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bekleyen iş yok'), findsOneWidget);
    });

    testWidgets('ana sayfadan açılan form ana sayfaya döner', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
      await tap(tester, find.text('Yeni duyuru'));
      await tap(tester, find.byType(BackButton));
      expect(find.text('Bekleyen iş yok'), findsOneWidget);

      await tap(tester, find.text('Yeni duyuru'));
      await tester.enterText(find.byType(TextFormField).first, 'Yarım');
      await tester.pump();
      await tap(tester, find.byType(BackButton));
      await tap(tester, find.text('Kaydetmeden çık'));
      expect(find.text('Bekleyen iş yok'), findsOneWidget);
    });
  });

  group('Ana sayfa', () {
    final DateTime today = TurkeyTime.now();
    String day(int offset) => DateFormatter.isoDate(
          DateTime.utc(today.year, today.month, today.day + offset),
        );

    void fill() {
      server.roles = ['Yonetici'];
      server.dashboard = {
        'content': {
          'drafts': [
            {'module': 'news', 'count': 8},
            {'module': 'applicationGuides', 'count': 6},
          ],
          'upcomingEvents': 3,
          'missingDuties': [day(1)],
        },
        'requests': {
          'new': 5,
          'inProgress': 4,
          'overdue': 2,
          'overdueDays': 7,
          'satisfaction': {'average': 4.25, 'count': 12},
          'daily': [
            for (int i = 29; i >= 0; i--)
              {'date': day(-i), 'count': i == 3 ? 9 : 0},
          ],
          'categories': [
            {'category': 'water', 'count': 7},
            {'category': 'lighting', 'count': 2},
          ],
        },
        'recentLogs': [
          {
            'id': 1,
            'createdAt': '2026-12-28T22:30:00Z',
            'userName': 'Ayşe Y.',
            'module': 'announcements',
            'action': 'published',
            'targetName': 'Su kesintisi',
            'detail': null,
          },
        ],
      };
    }

    testWidgets('yönetici beş bölümü yan yana görür', (tester) async {
      fill();
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));

      expect(find.text('14'), findsOneWidget, reason: 'toplam taslak');
      expect(
        find.text('2 talep 7 günden uzun süredir bekliyor'),
        findsOneWidget,
      );
      expect(
        find.text('Yarın için nöbetçi eczane girilmemiş'),
        findsOneWidget,
      );
      expect(find.text('8 haber taslakta bekliyor'), findsOneWidget);
      expect(find.text('4,3 / 5'), findsOneWidget);
      expect(
        find.text('Memnuniyet (12 puan)'),
        findsOneWidget,
      );
      expect(find.text('6 başvuru rehberi taslakta bekliyor'), findsOneWidget);
      expect(find.text('Son 30 günde gelen talepler: 9'), findsOneWidget);
      expect(
        find.byTooltip('${DateFormatter.long(DateTime.parse(day(-3)))}: '
            '9 talep'),
        findsOneWidget,
      );
      expect(find.text('Su ve Kanalizasyon'), findsOneWidget);
      expect(find.text('Duyuru yayımladı: Su kesintisi'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Hızlı ekle')).dy,
        tester.getTopLeft(find.text('Dikkat gerekenler')).dy,
      );

      await tap(tester, find.text('Tümünü gör'));
      expect(find.text('Henüz işlem kaydı yok.'), findsOneWidget);
    });

    testWidgets('dar ekranda bölümler alt alta dizilir', (tester) async {
      fill();
      await pumpPanel(tester, token: 'r0', size: const Size(360, 800));
      final List<double> tops = [
        for (final String text in [
          'Yeni talep',
          'İncelenen talep',
          'Memnuniyet (12 puan)',
          'Yayın bekleyen taslak',
          'Yaklaşan etkinlik',
          'Dikkat gerekenler',
          'Hızlı ekle',
          'Son 30 günde gelen talepler: 9',
          'Konulara göre, son 30 gün',
          'Son işlemler',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(tops.toSet(), hasLength(tops.length));
    });

    testWidgets('kart ve uyarılar listeyi filtreli açar', (tester) async {
      fill();
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));

      await tap(tester, find.text('İncelenen talep'));
      expect(
        server.requestQueries.last,
        {'status': 'inceleniyor', 'skip': '0'},
      );
      await tap(tester, find.text('Ana Sayfa'));
      await tap(tester, find.textContaining('uzun süredir'));
      expect(server.requestQueries.last, {'overdue': 'true', 'skip': '0'});
      await tap(tester, find.text('Tümü'));
      expect(server.requestQueries.last, {'skip': '0'});

      server.items.addAll([
        for (final (String title, bool isPublished) in [
          ('Taslak haber', false),
          ('Yayındaki haber', true),
        ])
          server._stored(title, {
            'title': title,
            'summary': 'Özet',
            'content': '',
            'category': 'parks',
            'imageUrl': null,
            'isPublished': isPublished,
          }),
      ]);
      await tap(tester, find.text('Ana Sayfa'));
      await tap(tester, find.text('8 haber taslakta bekliyor'));
      expect(find.text('Taslak haber'), findsOneWidget);
      expect(find.text('Yayındaki haber'), findsNothing);
      // Düzenlemeden dönünce filtre korunur.
      await tap(tester, find.text('Taslak haber'));
      await tap(tester, find.byType(BackButton));
      expect(find.text('Taslak haber'), findsOneWidget);
      expect(find.text('Yayındaki haber'), findsNothing);
    });

    testWidgets('görevli içerik bölümlerini görmez', (
      tester,
    ) async {
      fill();
      server.roles = ['BeyazMasa'];
      server.dashboard['content'] = null;
      server.dashboard['recentLogs'] = null;
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
      expect(find.text('Yeni talep'), findsOneWidget);
      expect(find.text('Yaklaşan etkinlik'), findsNothing);
      expect(find.text('Hızlı ekle'), findsNothing);
      expect(find.text('Son işlemler'), findsNothing);
    });

    testWidgets('sunucuya ulaşılamazsa yeniden denenir', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1000));
      expect(find.text('Yeni talep'), findsNothing);
      server.isOffline = true;
      await tap(tester, find.byTooltip('Yenile'));
      expect(find.textContaining('Sunucuya ulaşılamadı'), findsOneWidget);
      server.isOffline = false;
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('Bekleyen iş yok'), findsOneWidget);
    });
  });

  group('İşlem kayıtları', () {
    Map<String, dynamic> log(
      int id,
      String module,
      String action, {
      String? target,
      String? detail,
    }) =>
        {
          'id': id,
          'createdAt': '2026-12-28T22:30:00Z',
          'userName': 'Ayşe Y.',
          'module': module,
          'action': action,
          'targetName': target,
          'detail': detail,
        };

    testWidgets('yönetici kayıtları görür, filtreler ve eskileri açar', (
      tester,
    ) async {
      server.roles = ['Yonetici'];
      server.users.add({
        'id': 'u7',
        'email': 'ayse@agri.test',
        'fullName': 'Ayşe Yılmaz',
        'roles': ['Basin'],
        'isActive': true,
        'mustChangePassword': false,
      });
      server.auditLogs.addAll([
        log(3, 'requests', 'updated',
            target: 'BM-22222-22222', detail: 'Durum: Alındı → Çözüldü'),
        log(2, 'sessions', 'signedIn'),
        log(1, 'news', 'deleted', target: 'Eski haber'),
      ]);
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
      await tap(tester, find.text('İşlem Kayıtları'));

      expect(
        find.text('Beyaz Masa talebi düzenledi: BM-22222-22222'),
        findsOneWidget,
      );
      expect(find.text('Durum: Alındı → Çözüldü'), findsOneWidget);
      expect(find.text('Panele giriş yaptı'), findsOneWidget);
      // Cihazın saat dilimi ne olursa olsun Türkiye saati yazılır.
      expect(find.text('29 Aralık 2026 · 01:30'), findsNWidgets(2));

      await tap(tester, find.text('Daha fazla göster'));
      expect(server.auditQueries.last, {'before': '2'});
      expect(find.text('Haber sildi: Eski haber'), findsOneWidget);
      expect(find.text('Daha fazla göster'), findsNothing);

      await tap(tester, find.byKey(const ValueKey('user')));
      await tap(tester, find.text('Ayşe Yılmaz').last);
      expect(server.auditQueries.last, {'userId': 'u7'});
      await tap(tester, find.byKey(const ValueKey('module')));
      await tap(tester, find.text('Etkinlikler').last);
      expect(server.auditQueries.last, {'userId': 'u7', 'module': 'events'});
      expect(
        find.text('Seçtiğiniz filtrelere uygun kayıt yok.'),
        findsOneWidget,
      );
    });

    testWidgets('tarih aralığı ters seçilemez', (tester) async {
      server.roles = ['Yonetici'];
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 1400));
      await tap(tester, find.text('İşlem Kayıtları'));
      expect(find.text('Henüz işlem kaydı yok.'), findsOneWidget);

      await tap(tester, find.text('Bitiş'));
      await tap(tester, find.text('15'));
      await tap(tester, find.text('Tamam'));
      final String day = server.auditQueries.last['to']!;
      expect(day, endsWith('-15'));

      await tap(tester, find.text('Başlangıç'));
      await tap(tester, find.text('20'));
      await tap(tester, find.text('Tamam'));
      final String later = day.replaceRange(8, 10, '20');
      expect(server.auditQueries.last, {'from': later, 'to': later});

      await tap(tester, find.byTooltip('Bitiş: temizle'));
      expect(server.auditQueries.last, {'from': later});
    });

    testWidgets('yönetici olmayan göremez', (tester) async {
      await pumpPanel(tester, token: 'r0', size: const Size(1280, 800));
      expect(find.text('İşlem Kayıtları'), findsNothing);
      GoRouter.of(tester.element(find.text('Haberler'))).go('/islem-kayitlari');
      await tester.pumpAndSettle();
      expect(find.text('Bu bölüm için yetkiniz yok.'), findsOneWidget);
      expect(server.auditQueries, isEmpty);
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
