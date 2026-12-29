import 'package:agri_ortak/agri_ortak.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Girişsiz kullanıcının okuduğu bildirimler ve kapattığı konular.
abstract interface class NotificationDeviceStore {
  Future<Set<int>> readIds();
  Future<void> saveReadIds(Set<int> ids);
  Future<Set<NotificationCategory>> muted();
  Future<void> saveMuted(Set<NotificationCategory> categories);
}

class PreferencesNotificationStore implements NotificationDeviceStore {
  const PreferencesNotificationStore();

  static const String _readKey = 'notification_read_ids';
  static const String _mutedKey = 'notification_muted_categories';

  Future<List<String>> _list(String key) async =>
      (await SharedPreferences.getInstance()).getStringList(key) ?? const [];

  Future<void> _save(String key, Iterable<String> values) async =>
      (await SharedPreferences.getInstance())
          .setStringList(key, values.toList());

  @override
  Future<Set<int>> readIds() async =>
      {for (final String id in await _list(_readKey)) int.parse(id)};

  @override
  Future<void> saveReadIds(Set<int> ids) =>
      _save(_readKey, ids.map((id) => '$id'));

  @override
  Future<Set<NotificationCategory>> muted() async {
    final List<String> names = await _list(_mutedKey);
    return {
      for (final NotificationCategory category in NotificationCategory.values)
        if (names.contains(category.name)) category,
    };
  }

  @override
  Future<void> saveMuted(Set<NotificationCategory> categories) =>
      _save(_mutedKey, categories.map((category) => category.name));
}
