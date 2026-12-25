import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';
import 'admin_content.dart';
import 'content_type.dart';

/// Duyuru, haber, etkinlik ve ihale yönetimi. Bir kayıt değişince dinleyicilere haber verir,
/// böylece açık liste kendini yeniler.
class ContentRepository extends ChangeNotifier {
  ContentRepository(this._session);

  final AuthSession _session;

  Future<List<AdminContent>> fetchAll(ContentType type) async {
    final Object? json = await _session.send('GET', type.apiPath);
    return [
      for (final Object? item in json! as List<dynamic>)
        AdminContent.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<AdminContent> fetch(ContentType type, String id) async {
    final Object? json = await _session.send('GET', '${type.apiPath}/$id');
    return AdminContent.fromJson(json! as Map<String, dynamic>);
  }

  /// Görseli yükler ve kayıtta kullanılacak adresini döndürür.
  Future<String> uploadImage(Uint8List bytes) async {
    final Object? json =
        await _session.send('POST', '/api/admin/images', body: bytes);
    return (json! as Map<String, dynamic>)['imageUrl'] as String;
  }

  /// [id] yoksa yeni kayıt oluşturur.
  Future<void> save(ContentType type, ContentDraft draft, {String? id}) async {
    await _session.send(
      id == null ? 'POST' : 'PUT',
      id == null ? type.apiPath : '${type.apiPath}/$id',
      body: {
        'title': draft.title,
        ..._details(draft),
        if (type.hasImage) 'imageUrl': draft.imageUrl,
        'isPublished': draft.isPublished,
      },
    );
    notifyListeners();
  }

  Future<void> delete(ContentType type, String id) async {
    await _session.send('DELETE', '${type.apiPath}/$id');
    notifyListeners();
  }

  /// Türe özgü alanlar.
  static Map<String, Object?> _details(ContentDraft draft) {
    final EventSchedule? schedule = draft.schedule;
    if (schedule != null) {
      return {
        'category': draft.category,
        'content': draft.content,
        'startsAt': TurkeyTime.toApi(schedule.startsAt),
        'endsAt': _toApi(schedule.endsAt),
        'venue': schedule.venue,
      };
    }
    final TenderInfo? tender = draft.tender;
    if (tender != null) {
      return {
        'summary': draft.summary,
        'tenderAt': _toApi(tender.tenderAt),
        'number': tender.number,
        'officialUrl': tender.officialUrl,
      };
    }
    return {
      'category': draft.category,
      'summary': draft.summary,
      'content': draft.content,
    };
  }

  static String? _toApi(DateTime? time) =>
      time == null ? null : TurkeyTime.toApi(time);
}
