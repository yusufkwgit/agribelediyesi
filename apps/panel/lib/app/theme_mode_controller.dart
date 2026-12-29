import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../platform/theme_mode_store.dart';

/// Kullanıcının bu cihazdaki görünüm seçimi.
class ThemeModeController extends ChangeNotifier {
  ThemeModeController(this._store);

  final ThemeModeStore _store;

  ThemeMode _mode = ThemeMode.light;
  ThemeMode get mode => _mode;

  /// Saklanan seçimi okur; yoksa açık mod kalır.
  Future<void> load() async {
    _mode = ThemeMode.values.asNameMap()[await _store.read()] ?? _mode;
    notifyListeners();
  }

  Future<void> select(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    await _store.write(mode.name);
  }
}

/// Açık, koyu ve sistem seçeneklerini açan düğme.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  static const Map<ThemeMode, (String, IconData)> _options = {
    ThemeMode.light: ('Açık mod', Icons.light_mode_outlined),
    ThemeMode.dark: ('Koyu mod', Icons.dark_mode_outlined),
    ThemeMode.system: ('Cihazın ayarı', Icons.brightness_auto_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final ThemeModeController controller = context.watch<ThemeModeController>();

    return PopupMenuButton<ThemeMode>(
      tooltip: 'Görünüm',
      icon: Icon(_options[controller.mode]!.$2),
      initialValue: controller.mode,
      onSelected: controller.select,
      itemBuilder: (_) => [
        for (final MapEntry(key: mode, value: (label, _)) in _options.entries)
          CheckedPopupMenuItem(
            value: mode,
            checked: mode == controller.mode,
            child: Text(label),
          ),
      ],
    );
  }
}
