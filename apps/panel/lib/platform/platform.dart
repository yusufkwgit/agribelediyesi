/// Web ve mobilde farklı çalışan parçalar: HTTP istemcisi, token ve görünüm
/// saklama, sekmeler arası kilit, dosya indirme.
library;

export 'platform_io.dart' if (dart.library.js_interop) 'platform_web.dart';
export 'theme_mode_store.dart';
export 'token_store.dart';
