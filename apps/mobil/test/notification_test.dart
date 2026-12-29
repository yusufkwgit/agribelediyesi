import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/account/data/account_session.dart';
import 'package:agri_belediyesi/features/account/data/citizen_token_store.dart';
import 'package:agri_belediyesi/features/notifications/data/repositories/notification_repository.dart';
import 'package:agri_belediyesi/features/white_desk/data/repositories/white_desk_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bildirim uçlarını taklit eder; `r1` ile tek vatandaş giriş yapabilir.
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  final List<String> calls = [];
  final Set<int> readOnServer = {};
  Map<String, dynamic> preferences = {
    'whiteDesk': true,
    'news': true,
    'announcements': true,
    'tenders': true,
  };
  bool failsToSave = false;

  static Map<String, dynamic> _item(
    int id,
    String title,
    String category, {
    String? target,
    String? targetId,
    String? trackingCode,
  }) =>
      {
        'id': id,
        'createdAt': '2026-12-20T21:30:00Z',
        'title': title,
        'message': '$title metni',
        'category': category,
        'target': target,
        'targetId': targetId,
        'url': null,
        'trackingCode': trackingCode,
      };

  static final List<Map<String, dynamic>> _public = [
    _item(
      2,
      'Genel duyuru',
      'announcements',
      target: 'announcement',
      targetId: '1',
    ),
    _item(1, 'Genel haber', 'news'),
  ];

  static final Map<String, dynamic> _personal = _item(
    3,
    'Talebiniz çözüldü',
    'whiteDesk',
    target: 'request',
    trackingCode: 'BM-HESAP-22222',
  );

  Map<String, dynamic> _list(List<Map<String, dynamic>> items) => {
        'items': [
          for (final item in items)
            if (preferences[item['category']] == true)
              {...item, 'isRead': readOnServer.contains(item['id'])},
        ],
        'unreadCount': 0,
      };

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    calls.add('$method $path');
    if (method != 'GET' && failsToSave) {
      throw const ApiException('Sunucuya ulaşılamadı.');
    }
    switch (path) {
      case '/api/notifications':
        return _list(_public);
      case '/api/citizen/refresh':
        return {
          'accessToken': 'a1',
          'refreshToken': 'r1',
          'user': {'email': 'ali@vatandas.test', 'fullName': 'Ali Veli'},
        };
      case '/api/citizen/logout':
        return null;
    }
    if (accessToken != 'a1') {
      throw const ApiException('Giriş gerekli.', statusCode: 401);
    }
    switch (path) {
      case '/api/citizen/notifications':
        return _list([_personal, ..._public]);
      case '/api/citizen/notifications/read-all':
        final int upToId = (body! as Map<String, dynamic>)['upToId'] as int;
        readOnServer.addAll([for (int id = 1; id <= upToId; id++) id]);
        return null;
      case '/api/citizen/notification-preferences':
        if (method == 'PUT') preferences = body! as Map<String, dynamic>;
        return preferences;
    }
    readOnServer.add(int.parse(path.split('/')[4]));
    return null;
  }
}

class _Requests extends MockWhiteDeskRepository {
  @override
  Future<List<CitizenRequest>> fetchRequests() async =>
      [await track('BM-HESAP-22222')];

  @override
  Future<CitizenRequest> track(String code, {bool remember = true}) async =>
      CitizenRequest(
        trackingCode: code,
        category: RequestCategory.cleaning,
        description: 'Çöp konteyneri dolu.',
        neighborhood: 'Abide',
        status: RequestStatus.cozuldu,
        reply: null,
        createdAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );
}

Future<AccountSession> _pump(
  WidgetTester tester,
  _FakeApi api, {
  bool isSignedIn = false,
}) async {
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final AccountSession session = AccountSession(
    api: api,
    tokenStore: MemoryTokenStore(isSignedIn ? 'r1' : null),
  );
  addTearDown(session.dispose);
  await tester.pumpWidget(
    AgriBelediyesiApp(
      key: UniqueKey(),
      accountSession: session,
      notificationRepository: ApiNotificationRepository(api, account: session),
      whiteDeskRepository: _Requests(),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> _openList(WidgetTester tester) =>
    _tap(tester, find.byIcon(Icons.notifications_outlined));

Future<void> _back(WidgetTester tester) => _tap(tester, find.byTooltip('Geri'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('misafirin okudukları cihazda kalır', (tester) async {
    final _FakeApi api = _FakeApi();
    await _pump(tester, api);
    expect(find.text('2'), findsOneWidget);

    await _openList(tester);
    expect(find.text('2 okunmamış'), findsOneWidget);
    // Türkiye saatiyle ertesi gündür.
    expect(find.textContaining('21 Aralık 2026'), findsNWidgets(2));
    await _tap(tester, find.text('Genel duyuru'));
    expect(find.text('Genel duyuru').hitTestable(), findsNothing);
    await _back(tester);
    expect(find.text('1 okunmamış'), findsOneWidget);

    // Uygulama yeniden açılınca da okunmuş kalır.
    await _pump(tester, api);
    await _openList(tester);
    expect(find.text('1 okunmamış'), findsOneWidget);
    await _tap(tester, find.text('Tümünü okundu yap'));
    expect(find.text('Hepsi okundu'), findsOneWidget);
    expect(api.calls.toSet(), {'GET /api/notifications'});
  });

  testWidgets('misafir konuları cihazında kapatır', (tester) async {
    final _FakeApi api = _FakeApi();
    await _pump(tester, api);
    await _tap(tester, find.text('Profil'));
    await _tap(tester, find.text('Bildirim Tercihleri'));
    expect(find.text('Giriş yapınca kullanılabilir'), findsOneWidget);
    expect(
      tester.widget<Switch>(find.byType(Switch).hitTestable().first).onChanged,
      isNull,
    );

    await _tap(tester, find.text('Duyurular'));
    await _tap(tester, find.text('Ana Sayfa'));
    expect(find.text('1'), findsOneWidget);
    await _openList(tester);
    expect(find.text('Genel haber'), findsOneWidget);
    expect(find.text('Genel duyuru'), findsNothing);
  });

  testWidgets('talep bildirimi giriş yapan vatandaşın talebini açar', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi();
    final AccountSession session = await _pump(tester, api, isSignedIn: true);
    expect(find.text('3'), findsOneWidget);
    await _openList(tester);
    await _tap(tester, find.text('Talebiniz çözüldü'));
    expect(find.text('Talep Detayı'), findsOneWidget);
    expect(find.text('BM-HESAP-22222').hitTestable(), findsOneWidget);
    expect(api.readOnServer, {3});

    await _back(tester);
    await _tap(tester, find.text('Tümünü okundu yap'));
    expect(api.readOnServer, {1, 2, 3});
    expect(find.text('Hepsi okundu'), findsOneWidget);

    // Çıkış yapınca kişisel bildirim ekranda kalmaz.
    await session.logout();
    await tester.pumpAndSettle();
    expect(find.text('Talebiniz çözüldü'), findsNothing);
    expect(find.text('Genel duyuru'), findsOneWidget);
  });

  testWidgets('tercihler hesaba kaydedilir, kaydedilemezse geri alınır', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi();
    await _pump(tester, api, isSignedIn: true);
    await _openList(tester);
    await _tap(tester, find.text('Tercihler'));
    await _tap(tester, find.widgetWithText(SwitchListTile, 'Beyaz Masa'));
    expect(api.preferences, {
      'whiteDesk': false,
      'news': true,
      'announcements': true,
      'tenders': true,
    });

    api.failsToSave = true;
    await _tap(tester, find.text('Haberler'));
    expect(find.text('Sunucuya ulaşılamadı.'), findsOneWidget);
    expect(api.preferences['news'], isTrue);
    expect(
      tester
          .widgetList<Switch>(find.byType(Switch).hitTestable())
          .map((item) => item.value),
      [false, true, true, true],
    );
  });

  testWidgets('kaydedilemeyen "tümünü okundu yap" geri alınır', (
    tester,
  ) async {
    final _FakeApi api = _FakeApi();
    await _pump(tester, api, isSignedIn: true);
    // Oturum yenileme de POST'tur; giriş tamamlandıktan sonra bozulur.
    api.failsToSave = true;
    await _openList(tester);
    await _tap(tester, find.text('Tümünü okundu yap'));
    expect(find.text('Sunucuya ulaşılamadı.'), findsOneWidget);
    expect(find.text('3 okunmamış'), findsOneWidget);
  });

  testWidgets('okunmamış sayısı uygulama açıkken yenilenir', (tester) async {
    final _FakeApi api = _FakeApi();
    await _pump(tester, api, isSignedIn: true);
    api.readOnServer.addAll([1, 2]);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });
}
