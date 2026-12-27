import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';

import '../../../account/data/account_session.dart';
import '../tracking_code_store.dart';

/// Vatandaşın formda girdiği bilgiler.
typedef NewRequest = ({
  RequestCategory category,
  String neighborhood,
  String locationNote,
  String description,
  String fullName,
  String phone,
  Uint8List? photo,
});

/// Beyaz Masa talepleri veri kaynağı. Başarısızlık [ApiException] olarak yansır.
abstract interface class WhiteDeskRepository {
  /// Hesaptaki ve bu cihazdan izlenen taleplerin güncel hâli.
  Future<List<CitizenRequest>> fetchRequests();

  /// Talebi takip koduyla sorgular; [remember] ise izlenenlere ekler.
  Future<CitizenRequest> track(String code, {bool remember = true});

  /// Talebi gönderir; dönen kayıtta takip kodu bulunur.
  Future<CitizenRequest> submit(NewRequest request);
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
    final List<CitizenRequest> own = await _fetchFromAccount();
    final Set<String> known = {for (final item in own) item.trackingCode};
    final List<CitizenRequest?> tracked = await Future.wait([
      for (final String code in await _codes.read())
        if (!known.contains(code)) _fetchIfExists(code),
    ]);
    return [...own, ...tracked.nonNulls];
  }

  @override
  Future<CitizenRequest> track(String code, {bool remember = true}) async {
    final CitizenRequest request = await _fetch(code);
    if (remember) await _remember(request);
    return request;
  }

  @override
  Future<CitizenRequest> submit(NewRequest request) async {
    final Uint8List? photo = request.photo;
    final AccountSession? account = _account;
    final bool isSignedIn = account != null && await account.ensureReady();
    final Object? json = await (isSignedIn ? account.send : _api.send)(
      'POST',
      _path,
      body: {
        'category': request.category.name,
        'neighborhood': request.neighborhood,
        'locationNote': request.locationNote,
        'description': request.description,
        'fullName': request.fullName,
        'phone': request.phone,
        if (photo != null) 'photo': base64Encode(photo),
      },
    );
    final CitizenRequest created =
        CitizenRequest.fromJson(json! as Map<String, dynamic>);
    // Hesaptaki talep cihaza yazılmaz; çıkış yapınca cihazda izi kalmaz.
    if (!isSignedIn) await _remember(created);
    return created;
  }

  Future<List<CitizenRequest>> _fetchFromAccount() async {
    final AccountSession? account = _account;
    if (account == null || !await account.ensureReady()) return const [];
    final Object? json = await account.send('GET', '/api/citizen/requests');
    return [
      for (final Object? item in json! as List<dynamic>)
        CitizenRequest.fromJson(item! as Map<String, dynamic>),
    ];
  }

  Future<CitizenRequest> _fetch(String code) async {
    final Object? json = await _api.send(
      'GET',
      '$_path/${code.replaceAll(_invalidCharacters, '')}',
    );
    return CitizenRequest.fromJson(json! as Map<String, dynamic>);
  }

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
}
