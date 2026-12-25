import 'package:agri_belediyesi/features/events/data/repositories/event_repository.dart';
import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: Uri.parse('http://api.test'));

  @override
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? accessToken,
  }) async {
    const Map<String, dynamic> item = {
      'id': 'e1',
      'title': 'Kış Masalları',
      'category': 'theatre',
      'venue': 'Kongre Merkezi',
      'imageUrl': '/uploads/a.jpg',
      'startsAt': '2026-12-24T10:00:00Z',
      'endsAt': '2026-12-24T12:00:00Z',
    };
    return switch (path) {
      '/api/events' => [item],
      '/api/events/e1' => {...item, 'content': 'Açıklama'},
      '/api/events/yok' => throw const ApiException('x', statusCode: 404),
      _ => throw const ApiException('x', statusCode: 500),
    };
  }
}

void main() {
  final EventRepository repository = ApiEventRepository(_FakeApi());

  test('etkinlikler API yanıtından okunur', () async {
    final Event event = (await repository.fetchUpcoming()).single;
    expect(event.category, EventCategory.theatre);
    expect(
      DateFormatter.range(event.startsAt, event.endsAt),
      '24 Aralık 2026 · 13:00 – 15:00',
    );
    expect((event.image! as NetworkImage).url, 'http://api.test/uploads/a.jpg');
    expect((await repository.findById('e1'))!.content, 'Açıklama');
  });

  test('yayında olmayan etkinlik null, sunucu hatası istisna olur', () async {
    expect(await repository.findById('yok'), isNull);
    await expectLater(repository.findById('x'), throwsA(isA<ApiException>()));
  });
}
