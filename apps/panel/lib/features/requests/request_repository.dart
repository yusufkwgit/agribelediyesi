import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_session.dart';

/// Listedeki talep; iletişim bilgisi yalnızca [AdminRequest] ile gelir.
typedef RequestSummary = ({
  String id,
  String trackingCode,
  RequestCategory category,
  String description,
  String neighborhood,
  RequestStatus status,
  bool hasPhoto,
  bool hasVideo,
  DateTime createdAt,
});

typedef RequestPage = ({List<RequestSummary> items, int total});

/// Talebin personele açık bütün bilgileri.
class AdminRequest {
  const AdminRequest({
    required this.id,
    required this.details,
    required this.locationNote,
    required this.fullName,
    required this.phone,
    required this.videoUrl,
  });

  factory AdminRequest.fromJson(Map<String, dynamic> json) => AdminRequest(
        id: json['id'] as String,
        details: CitizenRequest.fromJson(json),
        locationNote: json['locationNote'] as String?,
        fullName: json['fullName'] as String?,
        phone: json['phone'] as String,
        videoUrl: json['videoUrl'] as String?,
      );

  final String id;
  final CitizenRequest details;
  final String? locationNote;
  final String? fullName;
  final String phone;

  /// Oturum istemeyen, bir saat geçerli bağlantı; video yoksa `null`.
  final String? videoUrl;
}

/// Beyaz Masa talepleri. Bir talep güncellenince dinleyicilere haber verir.
class RequestRepository extends ChangeNotifier {
  RequestRepository(this._session);

  static const String _path = '/api/admin/requests';

  final AuthSession _session;

  /// Baştan [skip] kaydı atlayıp bir sayfa döndürür; en yeni talep öncedir.
  Future<RequestPage> fetchPage({
    RequestStatus? status,
    bool isOverdue = false,
    String search = '',
    int skip = 0,
  }) async {
    final Map<String, dynamic> json = await _session.send(
      'GET',
      _path,
      query: {
        if (status != null) 'status': status.name,
        if (isOverdue) 'overdue': 'true',
        if (search.isNotEmpty) 'search': search,
        'skip': '$skip',
      },
    ) as Map<String, dynamic>;
    return (
      items: [
        for (final Object? item in json['items'] as List<dynamic>)
          _summary(item! as Map<String, dynamic>),
      ],
      total: json['total'] as int,
    );
  }

  Future<AdminRequest> fetch(String id) async {
    final Object? json = await _session.send('GET', '$_path/$id');
    return AdminRequest.fromJson(json! as Map<String, dynamic>);
  }

  Future<Uint8List> fetchPhoto(String id, String photoId) =>
      _session.fetchBytes('$_path/$id/photos/$photoId');

  /// [afterPhoto] varsa kayıtlı "Sonrası" fotoğrafının yerine geçer.
  Future<void> update(
    String id, {
    required RequestStatus status,
    required String reply,
    Uint8List? afterPhoto,
    bool removeAfterPhoto = false,
  }) async {
    await _session.send(
      'PUT',
      '$_path/$id',
      body: FormBody(
        fields: {
          'status': status.name,
          'reply': reply,
          'removeAfterPhoto': '$removeAfterPhoto',
        },
        files: [
          if (afterPhoto != null)
            (
              field: 'afterPhoto',
              name: 'foto.jpg',
              length: afterPhoto.length,
              openRead: () => Stream.value(afterPhoto),
            ),
        ],
      ),
    );
    notifyListeners();
  }

  static RequestSummary _summary(Map<String, dynamic> json) => (
        id: json['id'] as String,
        trackingCode: json['trackingCode'] as String,
        category: RequestCategory.values.byName(json['category'] as String),
        description: json['description'] as String,
        neighborhood: json['neighborhood'] as String,
        status: RequestStatus.values.byName(json['status'] as String),
        hasPhoto: json['hasPhoto'] as bool,
        hasVideo: json['hasVideo'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );
}
