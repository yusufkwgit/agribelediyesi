import 'package:flutter/material.dart';

/// Beyaz Masa talebinin konusu. Adlar API'dekilerle aynıdır.
enum RequestCategory {
  water('Su ve Kanalizasyon', Icons.water_drop_outlined),
  road('Yol ve Kaldırım', Icons.add_road_outlined),
  cleaning('Temizlik ve Çöp', Icons.cleaning_services_outlined),
  lighting('Aydınlatma', Icons.lightbulb_outline),
  parks('Park ve Bahçe', Icons.park_outlined),
  transport('Ulaşım', Icons.directions_bus_outlined),
  other('Diğer', Icons.more_horiz);

  const RequestCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Talebin durumu. Adlar API'dekilerle aynıdır.
enum RequestStatus {
  alindi('Alındı'),
  inceleniyor('İnceleniyor'),
  cozuldu('Çözüldü'),
  reddedildi('Reddedildi');

  const RequestStatus(this.label);

  final String label;
}

/// Beyaz Masa talebi. İletişim bilgisi içermez.
class CitizenRequest {
  const CitizenRequest({
    required this.trackingCode,
    required this.category,
    required this.description,
    required this.neighborhood,
    required this.status,
    required this.reply,
    required this.createdAt,
    required this.updatedAt,
    this.photoIds = const [],
    this.afterPhotoId,
    this.rating,
    this.canRate = false,
  });

  factory CitizenRequest.fromJson(Map<String, dynamic> json) => CitizenRequest(
        trackingCode: json['trackingCode'] as String,
        category: RequestCategory.values.byName(json['category'] as String),
        description: json['description'] as String,
        neighborhood: json['neighborhood'] as String,
        status: RequestStatus.values.byName(json['status'] as String),
        reply: json['reply'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
        photoIds: (json['photos'] as List<dynamic>? ?? []).cast<String>(),
        afterPhotoId: json['afterPhoto'] as String?,
        rating: json['rating'] as int?,
        canRate: json['canRate'] as bool? ?? false,
      );

  /// Örnek: `BM-7K3QX-9TMWA`
  final String trackingCode;
  final RequestCategory category;
  final String description;
  final String neighborhood;
  final RequestStatus status;

  /// Belediyenin yanıtı; henüz yoksa `null`.
  final String? reply;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Vatandaşın fotoğrafları. Yalnızca talebi gönderen hesaba ve personele
  /// verilir; takip koduyla soran başkasına boş gelir.
  final List<String> photoIds;

  /// Belediyenin çözülen talebe eklediği "Sonrası" fotoğrafı.
  final String? afterPhotoId;

  /// Vatandaşın 1–5 arası memnuniyet puanı; verilmemişse `null`.
  final int? rating;

  /// Soran kişi şu anda puan verebilir.
  final bool canRate;
}
