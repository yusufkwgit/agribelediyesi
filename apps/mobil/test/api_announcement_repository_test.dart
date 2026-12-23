import 'dart:convert';

import 'package:agri_belediyesi/app/app.dart';
import 'package:agri_belediyesi/features/announcements/data/repositories/announcement_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ağ yerine sabit yanıt veren istemci.
class _FakeApi extends ApiClient {
  _FakeApi(this.respond) : super(baseUrl: Uri.parse('http://api.test'));

  final Object? Function(String path, Map<String, String>? query) respond;

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async =>
      respond(path, query);
}

final Map<String, dynamic> _item = jsonDecode('''
{"id":"a1","title":"Yol çalışması","summary":"Kısa özet",
 "content":"Uzun metin","category":"infrastructure",
 "publishedAt":"2026-12-17T09:30:00Z"}''') as Map<String, dynamic>;

void main() {
  test('son duyurular sınırla istenir', () async {
    Map<String, String>? sentQuery;
    final repository = ApiAnnouncementRepository(
      _FakeApi((path, query) {
        sentQuery = query;
        return [_item];
      }),
    );
    expect((await repository.fetchLatest()).single.title, 'Yol çalışması');
    expect(sentQuery, {'limit': '2'});
  });

  test('yayında olmayan duyuru null, diğer hatalar istisnadır', () async {
    ApiAnnouncementRepository failing(int status) => ApiAnnouncementRepository(
          _FakeApi((_, __) => throw ApiException('x', statusCode: status)),
        );
    expect(await failing(404).findById('a1'), isNull);
    await expectLater(failing(500).findById('a1'), throwsException);
  });

  testWidgets('ana sayfadan açılan detayda tam metin görünür', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AgriBelediyesiApp(
        announcementRepository: ApiAnnouncementRepository(
          _FakeApi((path, _) => path.endsWith('/a1') ? _item : [_item]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yol çalışması'));
    await tester.pumpAndSettle();
    expect(find.text('Uzun metin'), findsOneWidget);
  });
}
