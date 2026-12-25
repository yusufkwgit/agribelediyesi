import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Panelin düzenlediği rehber; vatandaşın görmediği ayarları da içerir.
typedef AdminApplicationGuide = ({
  ApplicationGuide details,
  bool isPublished,
  int sortOrder,
});

/// Başvuru rehberleri. Bir rehber değişince dinleyicilere haber verir.
class ApplicationGuideRepository extends ChangeNotifier {
  ApplicationGuideRepository(this._session);

  static const String _path = '/api/admin/application-guides';

  final AuthSession _session;

  Future<List<AdminApplicationGuide>> fetchAll() async {
    final Object? json = await _session.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        _parse(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminApplicationGuide> fetch(String id) async => _parse(
        await _session.send('GET', '$_path/$id') as Map<String, dynamic>,
      );

  /// [id] yoksa yeni rehber oluşturur.
  Future<void> save({
    required String? id,
    required String title,
    required String summary,
    required String phone,
    required String onlineUrl,
    required List<GuideSection> sections,
    required int sortOrder,
    required bool isPublished,
  }) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: {
        'title': title,
        'summary': summary,
        'phone': phone,
        'onlineUrl': onlineUrl,
        'sections': [
          for (final GuideSection section in sections) section.toJson(),
        ],
        'sortOrder': sortOrder,
        'isPublished': isPublished,
      },
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _session.send('DELETE', '$_path/$id');
    notifyListeners();
  }

  static AdminApplicationGuide _parse(Map<String, dynamic> json) => (
        details: ApplicationGuide.fromJson(json),
        isPublished: json['isPublished'] as bool,
        sortOrder: json['sortOrder'] as int,
      );
}
