import 'dart:convert';
import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';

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
  /// Bu cihazdan izlenen taleplerin güncel hâli.
  Future<List<CitizenRequest>> fetchRequests();

  /// Talebi takip koduyla sorgular ve izlenenlere ekler.
  Future<CitizenRequest> track(String code);

  /// Talebi gönderir; dönen kayıtta takip kodu bulunur.
  Future<CitizenRequest> submit(NewRequest request);
}

/// Talepleri belediye API'sine iletir.
class ApiWhiteDeskRepository implements WhiteDeskRepository {
  const ApiWhiteDeskRepository(
    this._api, {
    TrackingCodeStore codes = const DeviceTrackingCodeStore(),
  }) : _codes = codes;

  static const String _path = '/api/requests';
  static final RegExp _invalidCharacters = RegExp('[^A-Za-z0-9-]');

  final ApiClient _api;
  final TrackingCodeStore _codes;

  @override
  Future<List<CitizenRequest>> fetchRequests() async {
    final List<CitizenRequest?> requests = await Future.wait([
      for (final String code in await _codes.read()) _fetchIfExists(code),
    ]);
    return requests.nonNulls.toList();
  }

  @override
  Future<CitizenRequest> track(String code) async {
    final CitizenRequest request = await _fetch(code);
    await _remember(request);
    return request;
  }

  @override
  Future<CitizenRequest> submit(NewRequest request) async {
    final Uint8List? photo = request.photo;
    final Object? json = await _api.send(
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
    await _remember(created);
    return created;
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
  Future<CitizenRequest> track(String code) async => _requests.firstWhere(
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
