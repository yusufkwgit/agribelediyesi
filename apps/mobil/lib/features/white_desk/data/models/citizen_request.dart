import 'package:flutter/material.dart';

/// Talep konuları.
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

/// Talebin aşamaları; süreç bu sırayla ilerler.
enum RequestStatus {
  received('Alındı'),
  inReview('İnceleniyor'),
  resolved('Çözüldü');

  const RequestStatus(this.label);

  final String label;
}

/// Vatandaşın formda girdiği bilgiler.
class RequestDetails {
  const RequestDetails({
    required this.category,
    required this.neighborhood,
    required this.address,
    required this.description,
    required this.fullName,
    required this.phone,
  });

  factory RequestDetails.fromJson(Map<String, dynamic> json) => RequestDetails(
        category: RequestCategory.values.byName(json['category']! as String),
        neighborhood: json['neighborhood']! as String,
        address: json['address']! as String,
        description: json['description']! as String,
        fullName: json['fullName']! as String,
        phone: json['phone']! as String,
      );

  final RequestCategory category;
  final String neighborhood;
  final String address;
  final String description;
  final String fullName;
  final String phone;

  Map<String, dynamic> toJson() => {
        'category': category.name,
        'neighborhood': neighborhood,
        'address': address,
        'description': description,
        'fullName': fullName,
        'phone': phone,
      };
}

/// Takip numarası almış talep.
class CitizenRequest {
  const CitizenRequest({
    required this.trackingNumber,
    required this.createdAt,
    required this.status,
    required this.details,
  });

  factory CitizenRequest.fromJson(Map<String, dynamic> json) => CitizenRequest(
        trackingNumber: json['trackingNumber']! as String,
        createdAt: DateTime.parse(json['createdAt']! as String),
        status: RequestStatus.values.byName(json['status']! as String),
        details: RequestDetails.fromJson(
          json['details']! as Map<String, dynamic>,
        ),
      );

  /// Örnek: `BM-2026-0001`
  final String trackingNumber;
  final DateTime createdAt;
  final RequestStatus status;
  final RequestDetails details;

  Map<String, dynamic> toJson() => {
        'trackingNumber': trackingNumber,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'details': details.toJson(),
      };
}
