import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';
import 'admin_announcement.dart';

/// Duyuru yönetimi. Bir kayıt değişince dinleyicilere haber verir, böylece
/// açık liste kendini yeniler.
class AdminAnnouncementRepository extends ChangeNotifier {
  AdminAnnouncementRepository(this._session);

  static const String _path = '/api/admin/announcements';

  final AuthSession _session;

  Future<List<AdminAnnouncement>> fetchAll() async {
    final Object? json = await _session.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        AdminAnnouncement.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminAnnouncement> fetch(String id) async {
    final Object? json = await _session.send('GET', '$_path/$id');
    return AdminAnnouncement.fromJson(json! as Map<String, dynamic>);
  }

  /// [id] yoksa yeni kayıt oluşturur.
  Future<void> save(AnnouncementDraft draft, {String? id}) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? _path : '$_path/$id',
      body: {
        'title': draft.title,
        'summary': draft.summary,
        'content': draft.content,
        'category': draft.category.name,
        'isPublished': draft.isPublished,
      },
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _session.send('DELETE', '$_path/$id');
    notifyListeners();
  }
}
