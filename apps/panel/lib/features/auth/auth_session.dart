import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../../platform/platform.dart';
import 'panel_user.dart';

enum AuthStatus { restoring, unreachable, signedOut, signedIn }

/// Oturumu yönetir ve yetkili API isteklerini gönderir.
///
/// Access token yalnızca bellekte durur. Süresi dolunca bir kez yenilenir ve
/// istek tekrarlanır; yenilenemezse giriş ekranına dönülür.
class AuthSession extends ChangeNotifier {
  AuthSession({required ApiClient api, required TokenStore tokenStore})
      : _api = api,
        _store = tokenStore;

  final ApiClient _api;
  final TokenStore _store;

  AuthStatus _status = AuthStatus.restoring;
  PanelUser? _user;
  String? _accessToken;
  Future<void>? _refreshing;

  AuthStatus get status => _status;
  PanelUser? get user => _user;

  /// Uygulama açılışında önceki oturumu sürdürür.
  Future<void> restore() async {
    _setStatus(AuthStatus.restoring);
    try {
      await _refresh();
    } on ApiException catch (error) {
      if (!error.isUnauthorized) _setStatus(AuthStatus.unreachable);
    }
  }

  Future<void> login(String email, String password) async {
    final Object? json = await _api.send(
      'POST',
      '/api/auth/login',
      body: {
        'email': email,
        'password': password,
        'useCookie': _store.usesCookie,
      },
    );
    await _accept(json);
  }

  /// Sunucudaki oturum kapatılamazsa istisna fırlatır ve oturum açık kalır.
  Future<void> logout() async {
    try {
      await _refreshing;
    } on ApiException {
      // Oturum zaten kapanmış olabilir.
    }
    await _api.send(
      'POST',
      '/api/auth/logout',
      body: {'refreshToken': await _store.read()},
    );
    await _signOut();
  }

  /// Diğer cihazlardaki oturumlar kapanır, bu cihaz yeni oturumla devam eder.
  Future<void> changePassword(String current, String next) async {
    // Başka sekme aynı anda yenileme yapıp yeni cookie'yi ezmesin.
    Future<void> request() => runExclusive(
          () async => _accept(
            await _api.send(
              'POST',
              '/api/auth/change-password',
              body: {
                'currentPassword': current,
                'newPassword': next,
                'useCookie': _store.usesCookie,
              },
              accessToken: _accessToken,
            ),
          ),
        );
    try {
      return await request();
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;
    }
    await _refresh();
    await request();
  }

  /// Kullanıcı kendi kaydını değiştirince hesap bilgilerini tazeler.
  /// Başarısız olursa bilgiler sonraki token yenilemesinde güncellenir.
  Future<void> reloadUser() async {
    try {
      final Object? json = await send('GET', '/api/auth/me');
      _user = PanelUser.fromJson(json! as Map<String, dynamic>);
      notifyListeners();
    } on ApiException {
      return;
    }
  }

  /// Oturum açmış kullanıcı adına istek gönderir.
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) =>
      _authorized(
        (token) => _api.send(
          method,
          path,
          query: query,
          body: body,
          accessToken: token,
        ),
      );

  /// Yalnızca yetkili personele açık bir dosyayı indirir.
  Future<Uint8List> fetchBytes(String path) =>
      _authorized((token) => _api.fetchBytes(path, accessToken: token));

  /// Süresi dolan token'ı yenileyip isteği bir kez tekrarlar.
  Future<T> _authorized<T>(Future<T> Function(String? token) request) async {
    final String? token = _accessToken;
    try {
      return await request(token);
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;
    }
    // Bu istek sürerken başka bir istek token'ı yenilemiş olabilir.
    if (token == _accessToken) await _refresh();
    return request(_accessToken);
  }

  /// Eşzamanlı çağrılar tek bir yenilemeyi bekler.
  Future<void> _refresh() => _refreshing ??=
      runExclusive(_requestRefresh).whenComplete(() => _refreshing = null);

  Future<void> _requestRefresh() async {
    final String? token = await _store.read();
    if (token == null && !_store.usesCookie) {
      await _signOut();
      throw const ApiException('Oturum yok.', statusCode: 401);
    }
    try {
      await _accept(
        await _api.send(
          'POST',
          '/api/auth/refresh',
          body: {'refreshToken': token},
        ),
      );
    } on ApiException catch (error) {
      if (error.isUnauthorized) await _signOut();
      rethrow;
    }
  }

  Future<void> _accept(Object? json) async {
    final Map<String, dynamic> data = json! as Map<String, dynamic>;
    final String? refreshToken = data['refreshToken'] as String?;
    if (refreshToken != null) await _store.write(refreshToken);
    _accessToken = data['accessToken'] as String;
    _user = PanelUser.fromJson(data['user'] as Map<String, dynamic>);
    _setStatus(AuthStatus.signedIn);
  }

  Future<void> _signOut() async {
    await _store.clear();
    _accessToken = null;
    _user = null;
    _setStatus(AuthStatus.signedOut);
  }

  void _setStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }
}
