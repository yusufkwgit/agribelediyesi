/// Web ve mobilde farklı çalışan parçalar: HTTP istemcisi, token saklama ve
/// sekmeler arası kilit.
library;

export 'platform_io.dart' if (dart.library.js_interop) 'platform_web.dart';
export 'token_store.dart';
