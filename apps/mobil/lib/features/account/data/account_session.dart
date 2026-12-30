import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import 'citizen_token_store.dart';

enum AccountStatus {
  /// Önceki oturum sürdürülüyor.
  restoring,

  /// Cihazda oturum var ama sunucuya ulaşılamadı.
  unreachable,
  signedOut,
  signedIn,
}

typedef CitizenAccount = ({String email, String fullName});

/// Vatandaşın hesabı ve oturumu. Giriş isteğe bağlıdır; uygulamanın bütün
/// bölümleri hesapsız da çalışır.
///
/// Access token yalnızca bellekte durur. Süresi dolunca bir kez yenilenir ve
/// istek tekrarlanır. Başarısızlık [ApiException] olarak yansır.
class AccountSession extends ChangeNotifier {
  AccountSession({
    required ApiClient api,
    required CitizenTokenStore tokenStore,
  })  : _api = api,
        _store = tokenStore;

  static const String _path = '/api/citizen';

  final ApiClient _api;
  final CitizenTokenStore _store;

  AccountStatus _status = AccountStatus.restoring;
  CitizenAccount? _user;
  String? _accessToken;
  Future<void>? _refreshing;

  AccountStatus get status => _status;

  /// Giriş yapılmamışsa `null`.
  CitizenAccount? get user => _user;

  /// Uygulama açılışında önceki oturumu sürdürür.
  Future<void> restore() async {
    try {
      await _refresh();
    } on ApiException {
      // Durum _requestRefresh içinde güncellendi.
    }
  }

  /// Oturum durumu kesinleşince giriş yapılıp yapılmadığını döndürür.
  /// Cihazda oturum var ama sunucuya ulaşılamıyorsa [ApiException] atar;
  /// böylece giriş yapmış kişinin talebi yanlışlıkla hesapsız gönderilmez.
  Future<bool> ensureReady() async {
    if (_status case AccountStatus.restoring || AccountStatus.unreachable) {
      try {
        await _refresh();
      } on ApiException catch (error) {
        if (!error.isUnauthorized) rethrow;
      }
    }
    return _status == AccountStatus.signedIn;
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) =>
      _post('register', {
        'fullName': fullName,
        'email': email,
        'password': password,
        'privacyNoticeRead': true,
      });

  Future<void> resendCode(String email) =>
      _post('resend-code', {'email': email});

  Future<void> confirmEmail({
    required String email,
    required String code,
    required String password,
  }) async =>
      _accept(
        await _post('confirm-email', {
          'email': email,
          'code': code,
          'password': password,
        }),
      );

  /// E-posta henüz doğrulanmamışsa 403 durum koduyla başarısız olur ve
  /// sunucu yeni kod gönderir.
  Future<void> login(String email, String password) async =>
      _accept(await _post('login', {'email': email, 'password': password}));

  Future<void> forgotPassword(String email) =>
      _post('forgot-password', {'email': email});

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async =>
      _accept(
        await _post('reset-password', {
          'email': email,
          'code': code,
          'newPassword': newPassword,
        }),
      );

  Future<void> updateName(String fullName) async {
    final Object? json =
        await send('PUT', '$_path/me', body: {'fullName': fullName});
    _user = _parseUser(json);
    notifyListeners();
  }

  /// Diğer cihazlardaki oturumlar kapanır, bu cihaz yeni oturumla devam eder.
  Future<void> changePassword(String current, String next) async => _accept(
        await send(
          'POST',
          '$_path/change-password',
          body: {'currentPassword': current, 'newPassword': next},
        ),
      );

  Future<void> deleteAccount(String password) async {
    await send('POST', '$_path/delete-account', body: {'password': password});
    await _signOut();
  }

  /// Sunucuya ulaşılamasa da bu cihazdaki oturum kapanır.
  Future<void> logout() async {
    try {
      await _refreshing;
    } on ApiException {
      // Oturum zaten kapanmış olabilir.
    }
    final String? token = await _store.read();
    await _signOut();
    if (token == null) return;
    try {
      await _post('logout', {'refreshToken': token});
    } on ApiException {
      return;
    }
  }

  /// Giriş yapan vatandaş adına istek gönderir.
  Future<Object?> send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) =>
      _authorized(
        () => _api.send(
          method,
          path,
          query: query,
          body: body,
          accessToken: _accessToken,
        ),
      );

  /// Yalnızca giriş yapan vatandaşa açık bir dosyayı indirir.
  Future<Uint8List> fetchBytes(String path) =>
      _authorized(() => _api.fetchBytes(path, accessToken: _accessToken));

  /// Süresi dolan token'ı yenileyip isteği bir kez tekrarlar.
  Future<T> _authorized<T>(Future<T> Function() request) async {
    final String? token = _accessToken;
    try {
      return await request();
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;
    }
    // Bu istek sürerken başka bir istek token'ı yenilemiş olabilir.
    if (token == _accessToken) await _refresh();
    return request();
  }

  Future<Object?> _post(String action, Map<String, Object?> body) =>
      _api.send('POST', '$_path/$action', body: body);

  /// Eşzamanlı çağrılar tek bir yenilemeyi bekler.
  Future<void> _refresh() =>
      _refreshing ??= _requestRefresh().whenComplete(() => _refreshing = null);

  Future<void> _requestRefresh() async {
    final String? token = await _store.read();
    if (token == null) {
      await _signOut();
      throw const ApiException(
        'Oturumunuz sona erdi. Lütfen yeniden giriş yapın.',
        statusCode: 401,
      );
    }
    try {
      await _accept(await _post('refresh', {'refreshToken': token}));
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _signOut();
      } else if (_status == AccountStatus.restoring) {
        _setStatus(AccountStatus.unreachable);
      }
      rethrow;
    }
  }

  Future<void> _accept(Object? json) async {
    final Map<String, dynamic> data = json! as Map<String, dynamic>;
    await _store.write(data['refreshToken'] as String);
    _accessToken = data['accessToken'] as String;
    _user = _parseUser(data['user']);
    _setStatus(AccountStatus.signedIn);
  }

  Future<void> _signOut() async {
    await _store.clear();
    _accessToken = null;
    _user = null;
    _setStatus(AccountStatus.signedOut);
  }

  void _setStatus(AccountStatus status) {
    _status = status;
    notifyListeners();
  }

  static CitizenAccount _parseUser(Object? json) {
    final Map<String, dynamic> data = json! as Map<String, dynamic>;
    return (
      email: data['email'] as String,
      fullName: data['fullName'] as String,
    );
  }
}
