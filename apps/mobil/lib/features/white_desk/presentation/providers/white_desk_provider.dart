import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../data/repositories/white_desk_repository.dart';

/// Beyaz Masa ekranlarının ortak durumu: izlenen talepler, sorgu ve gönderim.
class WhiteDeskProvider extends LoadableProvider<List<CitizenRequest>> {
  WhiteDeskProvider({required WhiteDeskRepository whiteDeskRepository})
      : _whiteDeskRepository = whiteDeskRepository;

  final WhiteDeskRepository _whiteDeskRepository;
  final Map<String, CitizenRequest> _byCode = {};

  /// En yeni talep önce gelir.
  List<CitizenRequest> get requests => _byCode.values.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  CitizenRequest? findByCode(String code) => _byCode[code];

  /// Talebin güncel hâlini sorgular; başarısızlıkta [ApiException] atar.
  Future<CitizenRequest> track(String code) async =>
      _keep(await _whiteDeskRepository.track(code));

  /// Talebi gönderir; başarısızlıkta [ApiException] atar.
  Future<CitizenRequest> submit(NewRequest request) async =>
      _keep(await _whiteDeskRepository.submit(request));

  CitizenRequest _keep(CitizenRequest request) {
    _byCode[request.trackingCode] = request;
    notifyListeners();
    return request;
  }

  @override
  String get loadErrorMessage => 'Talepleriniz yüklenemedi.';

  @override
  Future<List<CitizenRequest>> fetch() async {
    final List<CitizenRequest> items =
        await _whiteDeskRepository.fetchRequests();
    _byCode
      ..clear()
      ..addAll({for (final item in items) item.trackingCode: item});
    return items;
  }
}
