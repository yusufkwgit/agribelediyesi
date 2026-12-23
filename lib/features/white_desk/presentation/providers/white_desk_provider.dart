import '../../../../shared/providers/loadable_provider.dart';
import '../../data/models/citizen_request.dart';
import '../../data/repositories/white_desk_repository.dart';

/// Beyaz Masa ekranlarının ortak durumu: kullanıcının talepleri ve gönderim.
class WhiteDeskProvider extends LoadableProvider<List<CitizenRequest>> {
  WhiteDeskProvider({required WhiteDeskRepository whiteDeskRepository})
      : _whiteDeskRepository = whiteDeskRepository;

  final WhiteDeskRepository _whiteDeskRepository;

  List<CitizenRequest> get requests => data ?? const [];

  CitizenRequest? findByTrackingNumber(String trackingNumber) {
    for (final CitizenRequest item in requests) {
      if (item.trackingNumber == trackingNumber) return item;
    }
    return null;
  }

  /// Talebi kaydedip listeyi yeniler; kaydedilemezse `null` döner.
  Future<CitizenRequest?> submit(RequestDetails details) async {
    final CitizenRequest request;
    try {
      request = await _whiteDeskRepository.submit(details);
    } on Exception {
      return null;
    }
    await load();
    return request;
  }

  @override
  String get loadErrorMessage => 'Talepleriniz yüklenemedi.';

  @override
  Future<List<CitizenRequest>> fetch() => _whiteDeskRepository.fetchRequests();
}
