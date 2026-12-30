import 'package:agri_ortak/agri_ortak.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/providers/loadable_provider.dart';
import '../data/neighborhood_repository.dart';

/// Seçilen mahalleyi cihazda saklar ve o mahallenin güncel durumunu verir.
class MyNeighborhoodProvider extends LoadableProvider<CityStatus> {
  MyNeighborhoodProvider({required NeighborhoodRepository repository})
      : _repository = repository;

  static const String _key = 'my_neighborhood';

  final NeighborhoodRepository _repository;
  String? _selected;

  String? get selected => _selected;

  /// Açık kalan ekranda süresi dolan bilgi de gösterilmez.
  RoadStatus? get road {
    final DateTime now = TurkeyTime.now();
    for (final RoadStatus item in data?.roads ?? const <RoadStatus>[]) {
      if (item.neighborhood == _selected &&
          item.state != null &&
          now.isBefore(item.validUntil)) {
        return item;
      }
    }
    return null;
  }

  List<NeighborhoodNotice> get notices {
    final DateTime now = TurkeyTime.now();
    return [
      if (_selected case final String name)
        for (final NeighborhoodNotice item
            in data?.notices ?? const <NeighborhoodNotice>[])
          if (item.covers(name) && now.isBefore(item.visibleUntil)) item,
    ];
  }

  Future<void> restore() async {
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      _selected ??= preferences.getString(_key);
    } on Exception {
      // Okunamazsa mahalle yeniden seçilir.
    }
    await load();
  }

  Future<void> select(String name) async {
    _selected = name;
    notifyListeners();
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      await preferences.setString(_key, name);
    } on Exception {
      // Saklanamazsa seçim uygulama kapanana kadar geçerlidir.
    }
    await load();
  }

  /// Mahalle seçilmeden istek gönderilmez.
  @override
  Future<void> load() async {
    if (_selected != null) await super.load();
  }

  @override
  String get loadErrorMessage => 'Mahalle durumu yüklenemedi.';

  @override
  Future<CityStatus> fetch() => _repository.fetchStatus();
}
