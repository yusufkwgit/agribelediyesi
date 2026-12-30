import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient clientReturning(int status, String body) => ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      httpClient: MockClient(
        (_) async => http.Response.bytes(utf8.encode(body), status),
      ),
    );

Matcher failsWith(String message, int? status) => throwsA(
      isA<ApiException>()
          .having((e) => e.message, 'message', message)
          .having((e) => e.statusCode, 'statusCode', status),
    );

void main() {
  test('istek adresi, token ve gövde doğru kurulur', () async {
    late http.Request sent;
    final ApiClient client = ApiClient(
      baseUrl: Uri.parse('http://api.test:5099'),
      httpClient: MockClient((request) async {
        sent = request;
        return http.Response('', 204);
      }),
    );

    final Object? result = await client.send(
      'POST',
      '/api/x',
      query: {'limit': '2'},
      body: {'ad': 'Ağrı'},
      accessToken: 'abc',
    );

    expect(result, isNull);
    expect(sent.url.toString(), 'http://api.test:5099/api/x?limit=2');
    expect(sent.headers['Authorization'], 'Bearer abc');
    expect(jsonDecode(utf8.decode(sent.bodyBytes)), {'ad': 'Ağrı'});
  });

  test('dosya ham bayt olarak gönderilir', () async {
    late http.Request sent;
    final ApiClient client = ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      httpClient: MockClient((request) async {
        sent = request;
        return http.Response('', 204);
      }),
    );
    await client.send('POST', '/', body: Uint8List.fromList([1, 200]));
    expect(sent.headers['Content-Type'], 'application/octet-stream');
    expect(sent.bodyBytes, [1, 200]);
  });

  test('görsel baytları okunur, hatası mesaja çevrilir', () async {
    final ApiClient client = ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      httpClient: MockClient(
        (request) async => request.headers['Authorization'] == 'Bearer a'
            ? http.Response.bytes([255, 216], 200)
            : http.Response('', 403),
      ),
    );
    expect(await client.fetchBytes('/f', accessToken: 'a'), [255, 216]);
    await expectLater(
      client.fetchBytes('/f'),
      failsWith('Bu işlem için yetkiniz yok.', 403),
    );
  });

  test('talep takip yanıtından okunur', () {
    final CitizenRequest item = CitizenRequest.fromJson(const {
      'trackingCode': 'BM-22222-33333',
      'category': 'lighting',
      'description': 'Lamba yanmıyor',
      'neighborhood': 'Abide',
      'status': 'inceleniyor',
      'reply': null,
      'createdAt': '2026-12-25T09:00:00Z',
      'updatedAt': '2026-12-25T10:00:00Z',
      'photos': ['f1'],
      'afterPhoto': 'f2',
      'rating': 4,
      'canRate': true,
    });
    expect(item.status, RequestStatus.inceleniyor);
    expect(item.reply, isNull);
    expect(item.photoIds, ['f1']);
    expect((item.afterPhotoId, item.rating, item.canRate), ('f2', 4, true));
    expect(item.updatedAt.toUtc(), DateTime.utc(2026, 12, 25, 10));
  });

  test('haber görselinin adresi API adresiyle tamamlanır', () {
    NewsArticle parse(String? imageUrl) => NewsArticle.fromJson(
          {
            'id': '1',
            'title': 'Başlık',
            'summary': 'Özet',
            'category': 'parks',
            'imageUrl': imageUrl,
            'publishedAt': '2026-12-17T09:30:00Z',
          },
          baseUrl: Uri.parse('http://api.test:5099'),
        );
    expect(
      (parse('/uploads/a.jpg').image! as NetworkImage).url,
      'http://api.test:5099/uploads/a.jpg',
    );
    expect(parse(null).image, isNull);
  });

  test('hata yanıtları okunur mesaja çevrilir', () async {
    await expectLater(
      clientReturning(400, '{"errors":{"Title":["Başlık zorunludur."]}}')
          .send('GET', '/'),
      failsWith('Başlık zorunludur.', 400),
    );
    await expectLater(
      clientReturning(401, '{"detail":"Şifre hatalı."}').send('GET', '/'),
      failsWith('Şifre hatalı.', 401),
    );
    await expectLater(
      clientReturning(502, '<html>').send('GET', '/'),
      failsWith('Bir sorun oluştu. Lütfen tekrar deneyin.', 502),
    );
  });

  test('form alanları ve dosyalar her denemede baştan gönderilir', () async {
    final List<http.Request> sent = [];
    final ApiClient client = ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      httpClient: MockClient((request) async {
        sent.add(request);
        return http.Response('', 204);
      }),
    );
    final FormBody body = FormBody(
      fields: const {'ad': 'Ağrı'},
      files: [
        (
          field: 'video',
          name: 'video',
          length: 3,
          openRead: () => Stream.value(utf8.encode('abc')),
        ),
      ],
    );
    await client.send('POST', '/', body: body, accessToken: 't');
    await client.send('POST', '/', body: body);
    expect(sent.first.headers['Authorization'], 'Bearer t');
    for (final http.Request request in sent) {
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data; boundary='),
      );
      final String text = utf8.decode(request.bodyBytes);
      expect(text, contains('name="ad"'));
      expect(text, contains('Ağrı'));
      expect(text, contains('name="video"; filename="video"'));
      expect(text, contains('abc'));
    }
  });

  test('sunucuya ulaşılamazsa durum kodu olmaz', () async {
    final ApiClient client = ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      httpClient: MockClient((_) => throw http.ClientException('yok')),
    );
    await expectLater(
      client.send('GET', '/'),
      failsWith('Sunucuya ulaşılamadı. Bağlantınızı kontrol edin.', null),
    );
  });

  test('duyuru JSON verisinden okunur, tarih yerel saate çevrilir', () {
    final Announcement item = Announcement.fromJson(const {
      'id': '1',
      'title': 'Başlık',
      'summary': 'Özet',
      'category': 'zoning',
      'publishedAt': '2026-12-17T09:30:00Z',
    });
    expect(item.category, AnnouncementCategory.zoning);
    expect(item.content, isEmpty);
    expect(item.publishedAt.isUtc, isFalse);
    expect(item.publishedAt.toUtc(), DateTime.utc(2026, 12, 17, 9, 30));
  });
}
