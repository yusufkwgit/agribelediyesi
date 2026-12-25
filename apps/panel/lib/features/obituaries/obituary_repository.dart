import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Paneldeki vefat ilanı; taslak da olabilir.
class AdminObituary {
  const AdminObituary({
    required this.id,
    required this.details,
    required this.isPublished,
    required this.isPast,
  });

  factory AdminObituary.fromJson(Map<String, dynamic> json) => AdminObituary(
        id: json['id'] as String,
        details: Obituary.fromJson(json),
        isPublished: json['isPublished'] as bool,
        isPast: json['isPast'] as bool? ?? false,
      );

  final String id;
  final Obituary details;
  final bool isPublished;

  /// Gösterim süresi dolmuş ilan; vatandaşın listesinde görünmez.
  final bool isPast;
}

/// Vefat ilanı yönetimi. Bir kayıt değişince dinleyicilere haber verir.
class ObituaryRepository extends ChangeNotifier {
  ObituaryRepository(this._session);

  static const String _path = '/api/admin/obituaries';

  final AuthSession _session;

  Future<List<AdminObituary>> fetchAll() async {
    final Object? json = await _session.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        AdminObituary.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminObituary> fetch(String id) async {
    final Object? json = await _session.send('GET', '$_path/$id');
    return AdminObituary.fromJson(json! as Map<String, dynamic>);
  }

  /// [id] yoksa yeni ilan oluşturur.
  Future<void> save(
    Obituary item, {
    required bool isPublished,
    String? id,
  }) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: {
        'fullName': item.fullName,
        'age': item.age,
        'neighborhood': item.neighborhood,
        'funeralDate': DateFormatter.isoDate(item.funeralDate),
        'status': item.status?.name,
        'mosque': item.mosque,
        'cemetery': item.cemetery,
        'condolenceAddress': item.condolenceAddress,
        'isPublished': isPublished,
      },
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _session.send('DELETE', '$_path/$id');
    notifyListeners();
  }
}
