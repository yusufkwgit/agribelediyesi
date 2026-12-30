import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';

import '../../../account/data/account_session.dart';
import '../media_picker.dart';
import '../tracking_code_store.dart';

typedef RequestVideo = ({XFile file, int length});

/// Vatandaşın formda girdiği bilgiler.
typedef NewRequest = ({
  RequestCategory category,
  String neighborhood,
  String locationNote,
  String description,
  String fullName,
  String phone,
  List<Uint8List> photos,
  RequestVideo? video,
});

/// Beyaz Masa talepleri veri kaynağı. Başarısızlık [ApiException] olarak yansır.
abstract interface class WhiteDeskRepository {
  /// Giriş yapılmışsa yalnızca hesaptaki, yapılmamışsa bu cihazda izlenen
  /// taleplerin güncel hâli.
  Future<List<CitizenRequest>> fetchRequests();

  /// Talebi takip koduyla sorgular. [remember] ise ve giriş yapılmamışsa
  /// cihazda izlenenlere ekler.
  Future<CitizenRequest> track(String code, {bool remember = true});

  /// Talebi gönderir; dönen kayıtta takip kodu bulunur.
  Future<CitizenRequest> submit(NewRequest request);

  /// Çözülen talebe bir kez verilebilen 1–5 arası puan.
  Future<CitizenRequest> rate(String code, int rating);

  /// Talebin [CitizenRequest] içinde kimliği verilen fotoğrafı.
  Future<Uint8List> fetchPhoto(String code, String photoId);
}

/// Talepleri belediye API'sine iletir.
class ApiWhiteDeskRepository implements WhiteDeskRepository {
  const ApiWhiteDeskRepository(
    this._api, {
    AccountSession? account,
    TrackingCodeStore codes = const DeviceTrackingCodeStore(),
  })  : _account = account,
        _codes = codes;

  static const String _path = '/api/requests';
  static final RegExp _invalidCharacters = RegExp('[^A-Za-z0-9-]');

  final ApiClient _api;
  final AccountSession? _account;
  final TrackingCodeStore _codes;

  @override
  Future<List<CitizenRequest>> fetchRequests() async {
    final AccountSession? account = _account;
    // Cihazdaki kodlar başka birinin olabilir; hesabın listesine karışmaz.
    if (account != null && await account.ensureReady()) {
      return _fetchFromAccount(account);
    }
    final List<CitizenRequest?> tracked = await Future.wait([
      for (final String code in await _codes.read()) _fetchIfExists(code),
    ]);
    return tracked.nonNulls.toList();
  }

  @override
  Future<CitizenRequest> track(String code, {bool remember = true}) async {
    final CitizenRequest request = await _fetch(code);
    if (remember && _account?.status != AccountStatus.signedIn) {
      await _remember(request);
    }
    return request;
  }

  @override
  Future<CitizenRequest> submit(NewRequest request) async {
    final RequestVideo? video = request.video;
    final AccountSession? account = _account;
    final bool isSignedIn = account != null && await account.ensureReady();
    // Oturumun süresi dolduysa video iki kez yüklenmeden önce yenilensin.
    if (isSignedIn && video != null) await _fetchFromAccount(account);
    final Object? json = await (isSignedIn ? account.send : _api.send)(
      'POST',
      _path,
      body: FormBody(
        fields: {
          'category': request.category.name,
          'neighborhood': request.neighborhood,
          'locationNote': request.locationNote,
          'description': request.description,
          'fullName': request.fullName,
          'phone': request.phone,
        },
        files: [
          for (final Uint8List photo in request.photos)
            (
              field: 'photos',
              name: 'foto.jpg',
              length: photo.length,
              openRead: () => Stream.value(photo),
            ),
          if (video != null)
            (
              field: 'video',
              name: 'video',
              length: video.length,
              openRead: video.file.openRead,
            ),
        ],
      ),
    );
    final CitizenRequest created =
        CitizenRequest.fromJson(json! as Map<String, dynamic>);
    // Hesaptaki talep cihaza yazılmaz; çıkış yapınca cihazda izi kalmaz.
    if (!isSignedIn) await _remember(created);
    return created;
  }

  Future<List<CitizenRequest>> _fetchFromAccount(
    AccountSession account,
  ) async {
    final Object? json = await account.send('GET', '/api/citizen/requests');
    return [
      for (final Object? item in json! as List<dynamic>)
        CitizenRequest.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<CitizenRequest> _fetch(String code) async {
    final Object? json = await (await _sender())('GET', _pathOf(code));
    return CitizenRequest.fromJson(json! as Map<String, dynamic>);
  }

  @override
  Future<CitizenRequest> rate(String code, int rating) async {
    final Object? json = await (await _sender())(
      'POST',
      '${_pathOf(code)}/rating',
      body: {'rating': rating},
    );
    return CitizenRequest.fromJson(json! as Map<String, dynamic>);
  }

  @override
  Future<Uint8List> fetchPhoto(String code, String photoId) async {
    final AccountSession? account = _account;
    final bool isSignedIn = account != null && await account.ensureReady();
    return (isSignedIn ? account.fetchBytes : _api.fetchBytes)(
      '${_pathOf(code)}/photos/$photoId',
    );
  }

  /// Vatandaşın kendi fotoğrafları yalnızca hesabına açıldığından, giriş
  /// yapılmışsa talep hesap adına sorgulanır.
  Future<
      Future<Object?> Function(
        String method,
        String path, {
        Object? body,
      })> _sender() async {
    final AccountSession? account = _account;
    return account != null && await account.ensureReady()
        ? account.send
        : _api.send;
  }

  static String _pathOf(String code) =>
      '$_path/${code.replaceAll(_invalidCharacters, '')}';

  /// Belediyenin sildiği talep listeyi bozmaz.
  Future<CitizenRequest?> _fetchIfExists(String code) async {
    try {
      return await _fetch(code);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Kod cihaza yazılamasa da işlem başarılıdır; kod zaten ekranda gösterilir.
  Future<void> _remember(CitizenRequest request) async {
    try {
      await _codes.add(request.trackingCode);
    } on Exception {
      return;
    }
  }
}

/// Testlerde kullanılan, talepleri bellekte tutan veri kaynağı.
class MockWhiteDeskRepository implements WhiteDeskRepository {
  final List<CitizenRequest> _requests = [
    CitizenRequest(
      trackingCode: 'BM-22222-22222',
      category: RequestCategory.lighting,
      description: 'Sokak lambası üç gündür yanmıyor.',
      neighborhood: 'Abide Mahallesi',
      status: RequestStatus.inceleniyor,
      reply: 'Ekibimiz yönlendirildi.',
      createdAt: DateTime(2026, 9, 20, 20, 15),
      updatedAt: DateTime(2026, 9, 21, 9),
    ),
    CitizenRequest(
      trackingCode: 'BM-33333-33333',
      category: RequestCategory.road,
      description: 'Kaldırım taşları yerinden çıkmış.',
      neighborhood: 'Fatih Mahallesi',
      status: RequestStatus.cozuldu,
      reply: null,
      createdAt: DateTime(2026, 9, 12, 11, 40),
      updatedAt: DateTime(2026, 9, 14, 16),
      photoIds: const ['once'],
      afterPhotoId: 'sonra',
      canRate: true,
    ),
  ];

  @override
  Future<List<CitizenRequest>> fetchRequests() async => List.of(_requests);

  @override
  Future<CitizenRequest> track(String code, {bool remember = true}) async =>
      _requests.firstWhere(
        (request) => request.trackingCode == code,
        orElse: () => throw const ApiException(
          'Bu koda ait talep bulunamadı.',
          statusCode: 404,
        ),
      );

  @override
  Future<CitizenRequest> submit(NewRequest request) async {
    final DateTime now = DateTime.now();
    final CitizenRequest created = CitizenRequest(
      trackingCode: 'BM-44444-${44444 + _requests.length}',
      category: request.category,
      description: request.description,
      neighborhood: request.neighborhood,
      status: RequestStatus.alindi,
      reply: null,
      createdAt: now,
      updatedAt: now,
    );
    _requests.add(created);
    return created;
  }

  @override
  Future<CitizenRequest> rate(String code, int rating) async {
    final int index =
        _requests.indexWhere((request) => request.trackingCode == code);
    final CitizenRequest old = _requests[index];
    return _requests[index] = CitizenRequest(
      trackingCode: old.trackingCode,
      category: old.category,
      description: old.description,
      neighborhood: old.neighborhood,
      status: old.status,
      reply: old.reply,
      createdAt: old.createdAt,
      updatedAt: old.updatedAt,
      photoIds: old.photoIds,
      afterPhotoId: old.afterPhotoId,
      rating: rating,
    );
  }

  @override
  Future<Uint8List> fetchPhoto(String code, String photoId) async => _pixel;

  /// 1×1 PNG.
  static final Uint8List _pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}
