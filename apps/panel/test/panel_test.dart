import 'dart:convert';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:agri_panel/app/app.dart';
import 'package:agri_panel/features/auth/auth_session.dart';
import 'package:agri_panel/platform/platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  final List<Map<String, dynamic>> items = [];

  void expireAccessToken() => _accessToken = 'expired';

  Future<http.Response> _handle(http.Request request) async {
    if (isOffline) throw http.ClientException('offline');
    final String path = request.url.path;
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

    final String? id =
        request.url.pathSegments.length > 3 ? request.url.pathSegments[3] : null;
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

  Map<String, dynamic> _stored(String id, Map<String, dynamic> body) => {
        ...body,
        'id': id,
        'publishedAt':
            body['isPublished'] as bool ? '2026-12-20T10:00:00Z' : null,
        'updatedAt': '2026-12-20T10:00:00Z',
      };

  http.Response _tokens() {
    _version++;
    _accessToken = 'a$_version';
    refreshToken = 'r$_version';
    return _json({
      'accessToken': _accessToken,
      'refreshToken': refreshToken,
      'user': {
        'id': '1',
        'email': 'basin@agri.test',
        'fullName': 'Basın Birimi',
        'roles': roles,
      },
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

  Future<void> pumpPanel(WidgetTester tester, {String? token}) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PanelApp(session: server.session(_MemoryStore(token))),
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
    await tester.tap(find.byType(DropdownButtonFormField<AnnouncementCategory>));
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
    server.roles = ['BeyazMasa'];
    await pumpPanel(tester, token: 'r0');
    expect(find.textContaining('yetkisi yok'), findsOneWidget);
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);
  });
}
