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

/// Takip koduyla sorgulanan talep. İletişim bilgisi ve fotoğraf içermez.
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
}
