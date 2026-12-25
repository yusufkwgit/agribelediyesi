import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:agri_panel/app/app.dart';
import 'package:agri_panel/features/auth/auth_session.dart';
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
    server.roles = ['BeyazMasa'];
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
    expect(find.textContaining('yalnızca yöneticilere'), findsOneWidget);
    await tap(tester, find.text('Haberler'));
    expect(find.text('Yeni haber'), findsOneWidget);
  });
}
