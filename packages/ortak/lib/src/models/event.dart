import 'package:flutter/painting.dart';

import '../utils/turkey_time.dart';

/// Etkinlik türleri. Adları API'deki değerlerle aynıdır.
enum EventCategory {
  panel('Panel'),
  meeting('Buluşma'),
  theatre('Tiyatro'),
  concert('Konser'),
  exhibition('Sergi'),
  workshop('Atölye'),
  festival('Festival'),
  sports('Spor'),
  other('Diğer');

  const EventCategory(this.label);

  final String label;
}

/// Yayındaki belediye etkinliği.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.category,
    required this.startsAt,
    required this.venue,
    this.endsAt,
    this.content = '',
    this.image,
  });

  /// API görsel adresini sunucuya göre verir; [baseUrl] ile tamamlanır.
  factory Event.fromJson(Map<String, dynamic> json, {required Uri baseUrl}) {
    final String? imageUrl = json['imageUrl'] as String?;
    final String? endsAt = json['endsAt'] as String?;
    return Event(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String? ?? '',
      category: EventCategory.values.byName(json['category'] as String),
      startsAt: TurkeyTime.parse(json['startsAt'] as String),
      endsAt: endsAt == null ? null : TurkeyTime.parse(endsAt),
      venue: json['venue'] as String,
      image: imageUrl == null
          ? null
          : NetworkImage(baseUrl.resolve(imageUrl).toString()),
    );
  }

  final String id;
  final String title;
  final EventCategory category;

  /// Türkiye saatiyle.
  final DateTime startsAt;

  /// Türkiye saatiyle; bilinmiyorsa `null`.
  final DateTime? endsAt;
  final String venue;

  /// Açıklama; liste yanıtlarında gelmez, boş olabilir.
  final String content;
  final ImageProvider? image;
}
