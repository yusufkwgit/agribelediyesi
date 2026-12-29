import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/account/data/account_session.dart';
import 'package:agri_belediyesi/features/account/data/citizen_token_store.dart';
import 'package:agri_belediyesi/features/white_desk/data/repositories/white_desk_repository.dart';
import 'package:agri_belediyesi/features/white_desk/presentation/widgets/request_tile.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _email = 'ali@vatandas.test';
const String _password = 'Vatandas-Sifre-1';
const String _code = '123456';

/// Tek vatandaşı olan API. Access token'lar `a1`, `a2`... diye ilerler.
class _FakeApi extends ApiClient {
  _FakeApi({this.isConfirmed = true})
      : super(baseUrl: Uri.parse('http://api.test'));

  final List<String> calls = [];
  final List<String> accountCodes = ['BM-HESAP-22222'];
  bool isConfirmed;
  bool isOffline = false;
  String password = _password;
  String fullName = 'Ali Veli';
  int _version = 0;

  /// Access token'ın süresini doldurur.
  void expire() => _version++;

  Map<String, dynamic> _session() {
    _version++;
    return {
      'accessToken': 'a$_version',
      'refreshToken': 'r$_version',
      'user': _user,
    };
  }

  Map<String, dynamic> get _user => {'email': _email, 'fullName': fullName};

  static Map<String, dynamic> _request(String code) => {
        'trackingCode': code,
        'category': 'cleaning',
        'description': 'Çöp konteyneri dolu.',
        'neighborhood': 'Abide',
        'status': 'alindi',
        'reply': null,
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
    calls.add('$method $path');
    final Map<String, dynamic> data =
        body is Map<String, dynamic> ? body : const {};
    if (accessToken != null && accessToken != 'a$_version') {
      throw const ApiException('Oturum bitti.', statusCode: 401);
    }
    switch (path) {
      case '/api/citizen/register' ||
            '/api/citizen/resend-code' ||
            '/api/citizen/forgot-password' ||
            '/api/citizen/logout':
        return null;
      case '/api/citizen/login':
        if (data['password'] != password) {
          throw const ApiException('Şifre hatalı.', statusCode: 401);
        }
        if (!isConfirmed) throw const ApiException('x', statusCode: 403);
        return _session();
      case '/api/citizen/confirm-email' || '/api/citizen/reset-password':
        if (data['code'] != _code) {
          throw const ApiException('Kod hatalı.', statusCode: 400);
        }
        password = (data['newPassword'] ?? data['password']) as String;
        isConfirmed = true;
        return _session();
      case '/api/citizen/refresh':
        if (!(data['refreshToken'] as String).startsWith('r')) {
          throw const ApiException('Oturum bitti.', statusCode: 401);
        }
        return _session();
    }
    if (path.startsWith('/api/citizen') && accessToken == null) {
      throw const ApiException('Giriş gerekli.', statusCode: 401);
    }
    switch (path) {
      case '/api/citizen/me':
        fullName = data['fullName'] as String;
        return _user;
      case '/api/citizen/change-password':
        password = data['newPassword'] as String;
        return _session();
      case '/api/citizen/delete-account':
        if (data['password'] != password) {
          throw const ApiException('Şifre hatalı.', statusCode: 400);
        }
        return null;
      case '/api/citizen/requests':
        return [for (final String code in accountCodes) _request(code)];
      case '/api/requests':
        final String code =
            accessToken == null ? 'BM-CIHAZ-22222' : 'BM-YENI2-22222';
        if (accessToken != null) accountCodes.add(code);
        return _request(code);
    }
    return _request(path.split('/').last);
  }
}

const NewRequest _newRequest = (
  category: RequestCategory.cleaning,
  neighborhood: 'Abide',
  locationNote: '',
  description: 'Çöp konteyneri dolu.',
  fullName: '',
  phone: '05000000001',
  photos: [],
  video: null,
);

Future<AccountSession> _openProfile(
  WidgetTester tester,
  _FakeApi api, {
  String? token,
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final AccountSession session =
      AccountSession(api: api, tokenStore: MemoryTokenStore(token));
  addTearDown(session.dispose);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      accountSession: session,
      whiteDeskRepository: ApiWhiteDeskRepository(api, account: session),
    ),
  );
  await tester.pumpAndSettle();
  await tapText(tester, 'Profil');
  return session;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String field, String text) =>
    tester.enterText(
      find.byKey(ValueKey<String>('account-$field')).hitTestable(),
      text,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('kayıt, KVKK onayı ve kodla tamamlanır', (tester) async {
    final _FakeApi api = _FakeApi(isConfirmed: false);
    await _openProfile(tester, api);
    await tapText(tester, 'Kayıt Ol');
    await tapText(tester, 'Kayıt Ol');
    expect(find.text('Geçerli bir e-posta girin.'), findsOneWidget);
    expect(find.textContaining('okuyup işaretleyin'), findsOneWidget);
    expect(api.calls, isEmpty);

    await tapText(tester, 'Metni oku');
    expect(find.textContaining('TASLAK'), findsOneWidget);
    await tester.tap(find.byTooltip('Geri').hitTestable());
    await tester.pumpAndSettle();

    await enter(tester, 'name', 'Ali Veli');
    await enter(tester, 'email', _email);
    await enter(tester, 'password', _password);
    await tester.tap(find.byType(Checkbox));
    await tapText(tester, 'Kayıt Ol');
    expect(find.textContaining(_email), findsOneWidget);

    await enter(tester, 'code', '000000');
    await tapText(tester, 'Doğrula');
    expect(find.text('Kod hatalı.'), findsOneWidget);

    // Yeni kod ancak bekleme süresi dolunca istenebilir.
    expect(find.text('Yeni kod gönder'), findsNothing);
    await tester.pump(const Duration(seconds: 61));
    await tapText(tester, 'Yeni kod gönder');
    expect(api.calls.last, 'POST /api/citizen/resend-code');

    await enter(tester, 'code', _code);
    await tapText(tester, 'Doğrula');
    expect(find.text('Ali Veli'), findsOneWidget);
    expect(find.text('Misafir Kullanıcı'), findsNothing);
  });

  testWidgets('giriş yapılır, Google düğmesi pasiftir', (tester) async {
    await _openProfile(tester, _FakeApi());
    await tapText(tester, 'Giriş Yap');
    final OutlinedButton google = tester.widget(
      find.ancestor(
        of: find.text('Google ile giriş yap (Yakında)'),
        matching: find.bySubtype<OutlinedButton>(),
      ),
    );
    expect(google.onPressed, isNull);

    await enter(tester, 'email', _email);
    await enter(tester, 'password', 'yanlis');
    await tapText(tester, 'Giriş Yap');
    expect(find.text('Şifre hatalı.'), findsOneWidget);
    await enter(tester, 'password', _password);
    await tapText(tester, 'Giriş Yap');
    expect(find.text('Ali Veli'), findsOneWidget);
  });

  testWidgets('doğrulanmamış hesap girişte kod ister', (tester) async {
    await _openProfile(tester, _FakeApi(isConfirmed: false));
    await tapText(tester, 'Giriş Yap');
    await enter(tester, 'email', _email);
    await enter(tester, 'password', _password);
    await tapText(tester, 'Giriş Yap');
    expect(find.text('E-postanızı Doğrulayın'), findsOneWidget);
    await enter(tester, 'code', _code);
    await tapText(tester, 'Doğrula');
    expect(find.text('Ali Veli'), findsOneWidget);
  });

  testWidgets('unutulan şifre kodla yenilenir', (tester) async {
    final _FakeApi api = _FakeApi();
    await _openProfile(tester, api);
    await tapText(tester, 'Giriş Yap');
    await tapText(tester, 'Şifremi unuttum');
    await enter(tester, 'email', _email);
    await tapText(tester, 'Kod Gönder');
    await enter(tester, 'code', _code);
    await enter(tester, 'new-password', 'Yeni-Sifre-22');
    await tapText(tester, 'Şifremi Yenile');
    expect(api.password, 'Yeni-Sifre-22');
    expect(find.text('Ali Veli'), findsOneWidget);
  });

  testWidgets('ad ve şifre değişir, hesap şifreyle silinir', (tester) async {
    final _FakeApi api = _FakeApi();
    final AccountSession session = await _openProfile(tester, api, token: 'r0');
    await tapText(tester, 'Adımı Düzenle');
    await enter(tester, 'name', 'Ayşe Veli');
    await tapText(tester, 'Kaydet');
    expect(find.text('Ayşe Veli'), findsOneWidget);

    await tapText(tester, 'Şifre Değiştir');
    await enter(tester, 'password', _password);
    await enter(tester, 'new-password', 'Yeni-Sifre-22');
    await tapText(tester, 'Şifreyi Değiştir');
    expect(api.password, 'Yeni-Sifre-22');

    await tapText(tester, 'Hesabı Sil');
    await enter(tester, 'password', 'yanlis');
    await tapText(tester, 'Hesabımı Kalıcı Olarak Sil');
    expect(session.user, isNotNull);
    await enter(tester, 'password', 'Yeni-Sifre-22');
    await tapText(tester, 'Hesabımı Kalıcı Olarak Sil');
    expect(find.text('Misafir Kullanıcı'), findsOneWidget);
    expect(session.status, AccountStatus.signedOut);
  });

  testWidgets('hesaptaki talepler çıkış yapınca ekrandan ve cihazdan kalkar', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi();
    await _openProfile(tester, api, token: 'r0');
    await tapText(tester, 'Beyaz Masa');
    expect(find.byType(RequestTile), findsOneWidget);
    await tester.tap(find.byType(RequestTile));
    await tester.pumpAndSettle();
    expect(find.text('BM-HESAP-22222'), findsOneWidget);

    // Detay sayfası arkada açıkken çıkış yapılır.
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çıkış Yap');
    expect(find.text('Misafir Kullanıcı'), findsOneWidget);
    await tapText(tester, 'Beyaz Masa');
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('BM-HESAP-22222'), findsNothing);
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), isEmpty);
  });

  testWidgets('girişliyken yalnızca hesaptaki talepler listelenir', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'white_desk_tracking_codes': ['BM-CIHAZ-22222', 'BM-CIHAZ-33333'],
    });
    await _openProfile(tester, _FakeApi(), token: 'r0');
    await tapText(tester, 'Beyaz Masa');
    expect(find.byType(RequestTile), findsOneWidget);

    // Kodla sorgulanan talep açılır ama hesabın listesine eklenmez.
    await tester.enterText(
      find.byKey(const ValueKey<String>('tracking-code')),
      'BM-CIHAZ-22222',
    );
    await tapText(tester, 'Sorgula');
    expect(find.text('BM-CIHAZ-22222'), findsOneWidget);
    await tester.tap(find.byTooltip('Geri').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(RequestTile), findsOneWidget);

    // Çıkınca cihazda izlenenler geri gelir.
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çıkış Yap');
    await tapText(tester, 'Beyaz Masa');
    expect(find.byType(RequestTile), findsNWidgets(2));
  });

  testWidgets('bağlantı yokken oturum korunur ve yeniden denenir', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi()..isOffline = true;
    final AccountSession session = await _openProfile(tester, api, token: 'r0');
    expect(find.text('Hesabınıza ulaşılamadı'), findsOneWidget);

    // Talep yanlışlıkla hesapsız gönderilmez.
    final ApiWhiteDeskRepository repository =
        ApiWhiteDeskRepository(api, account: session);
    await expectLater(
      repository.submit(_newRequest),
      throwsA(isA<ApiException>()),
    );
    api.isOffline = false;
    await tapText(tester, 'Yeniden dene');
    expect(find.text('Ali Veli'), findsOneWidget);
  });

  test('süresi dolan token yenilenir, talep hesaba gönderilir', () async {
    final _FakeApi api = _FakeApi();
    final AccountSession session =
        AccountSession(api: api, tokenStore: MemoryTokenStore('r0'));
    final ApiWhiteDeskRepository repository =
        ApiWhiteDeskRepository(api, account: session);
    expect(await repository.fetchRequests(), hasLength(1));

    api.expire();
    api.calls.clear();
    await Future.wait([
      repository.submit(_newRequest),
      repository.fetchRequests(),
    ]);
    expect(
      api.calls.where((call) => call.endsWith('/refresh')),
      hasLength(1),
    );
    expect(api.accountCodes, contains('BM-YENI2-22222'));

    // Misafirin talebi cihazda izlenir.
    await session.logout();
    await repository.submit(_newRequest);
    expect(
      (await repository.fetchRequests()).single.trackingCode,
      'BM-CIHAZ-22222',
    );
  });

  test('geçersiz oturum misafire döner', () async {
    final MemoryTokenStore store = MemoryTokenStore('bozuk');
    final AccountSession session =
        AccountSession(api: _FakeApi(), tokenStore: store);
    await session.restore();
    expect(session.status, AccountStatus.signedOut);
    expect(store.token, isNull);
  });
}
