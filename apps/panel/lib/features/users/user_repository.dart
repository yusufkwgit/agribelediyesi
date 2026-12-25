import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';
import '../auth/panel_user.dart';
import 'staff_user.dart';

/// Panel kullanıcılarının yönetimi. Bir kayıt değişince dinleyicilere haber verir.
class UserRepository extends ChangeNotifier {
  UserRepository(this._session);

  static const String _path = '/api/admin/users';

  final AuthSession _session;

  Future<List<StaffUser>> fetchAll() async {
    final Object? json = await _session.send('GET', _path);
    return [
      for (final Object? item in json! as List<dynamic>)
        StaffUser.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<StaffUser> fetch(String id) async {
    final Object? json = await _session.send('GET', '$_path/$id');
    return StaffUser.fromJson(json! as Map<String, dynamic>);
  }

  /// Geçici şifreyi döndürür. Şifre bir daha okunamaz.
  Future<String> create(StaffUserDraft draft) async {
    final Object? json =
        await _session.send('POST', _path, body: _toJson(draft));
    notifyListeners();
    return _temporaryPassword(json);
  }

  Future<void> update(String id, StaffUserDraft draft) async {
    await _session.send('PUT', '$_path/$id', body: _toJson(draft));
    notifyListeners();
  }

  /// Yeni geçici şifreyi döndürür. Kullanıcının açık oturumları kapanır.
  Future<String> resetPassword(String id) async {
    final Object? json =
        await _session.send('POST', '$_path/$id/reset-password');
    notifyListeners();
    return _temporaryPassword(json);
  }

  static String _temporaryPassword(Object? json) =>
      (json! as Map<String, dynamic>)['temporaryPassword'] as String;

  static Map<String, Object?> _toJson(StaffUserDraft draft) => {
        'fullName': draft.fullName,
        'email': draft.email,
        'roles': [for (final PanelRole role in draft.roles) role.apiName],
        'isActive': draft.isActive,
      };
}
