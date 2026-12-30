import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';

import '../../../../shared/providers/loadable_provider.dart';
import '../../../account/data/account_session.dart';
import '../../data/repositories/white_desk_repository.dart';

/// Beyaz Masa ekranlarının ortak durumu: izlenen talepler, sorgu ve gönderim.
class WhiteDeskProvider extends LoadableProvider<List<CitizenRequest>> {
  WhiteDeskProvider({
    required WhiteDeskRepository whiteDeskRepository,
    required AccountSession account,
  })  : _whiteDeskRepository = whiteDeskRepository,
        _account = account,
        _email = account.user?.email {
    account.addListener(_onAccountChanged);
  }

  final WhiteDeskRepository _whiteDeskRepository;
  final AccountSession _account;
  final Map<String, CitizenRequest> _byCode = {};

  /// "Taleplerim" listesindeki kodlar. Giriş yapan kişinin yalnızca koduyla
  /// sorguladığı talep [_byCode] içinde durur ama listelenmez.
  final Set<String> _listed = {};
  String? _email;

  /// Hesap değişince artar; önceki hesaptan geç gelen yanıtlar atılır.
  int _generation = 0;

  void _onAccountChanged() {
    if (_account.user?.email == _email) return;
    _email = _account.user?.email;
    _generation++;
    _byCode.clear();
    _listed.clear();
    load();
  }

  /// En yeni talep önce gelir.
  List<CitizenRequest> get requests => [
        for (final String code in _listed) _byCode[code]!,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  CitizenRequest? findByCode(String code) => _byCode[code];

  /// Talebin güncel hâlini sorgular; başarısızlıkta [ApiException] atar.
  Future<CitizenRequest> track(String code) async => _keep(
        await _whiteDeskRepository.track(code),
        isListed: _account.status != AccountStatus.signedIn,
      );

  /// Listedeki talebi tazeler; başarısızlıkta [ApiException] atar. Hesaptan
  /// çıkılınca listeden kalkan talep geri eklenmez.
  Future<void> refresh(String code) async {
    if (!_byCode.containsKey(code)) return;
    final CitizenRequest request =
        await _whiteDeskRepository.track(code, remember: false);
    if (_byCode.containsKey(code)) _keep(request);
  }

  /// Talebi gönderir; başarısızlıkta [ApiException] atar.
  Future<CitizenRequest> submit(NewRequest request) async =>
      _keep(await _whiteDeskRepository.submit(request), isListed: true);

  /// Çözülen talebi puanlar; başarısızlıkta [ApiException] atar.
  Future<void> rate(String code, int rating) async {
    final CitizenRequest request =
        await _whiteDeskRepository.rate(code, rating);
    if (_byCode.containsKey(code)) _keep(request);
  }

  Future<Uint8List> fetchPhoto(String code, String photoId) =>
      _whiteDeskRepository.fetchPhoto(code, photoId);

  CitizenRequest _keep(CitizenRequest request, {bool isListed = false}) {
    if (isListed) _listed.add(request.trackingCode);
    _byCode[request.trackingCode] = request;
    notifyListeners();
    return request;
  }

  @override
  String get loadErrorMessage => 'Talepleriniz yüklenemedi.';

  @override
  Future<List<CitizenRequest>> fetch() async {
    final int generation = _generation;
    final List<CitizenRequest> items =
        await _whiteDeskRepository.fetchRequests();
    if (generation != _generation) return items;
    // Koduyla açılmış talebin sayfası, liste yenilenince boşalmasın.
    _byCode
      ..removeWhere((code, _) => _listed.contains(code))
      ..addAll({for (final item in items) item.trackingCode: item});
    _listed
      ..clear()
      ..addAll([for (final item in items) item.trackingCode]);
    return items;
  }

  @override
  void dispose() {
    _account.removeListener(_onAccountChanged);
    super.dispose();
  }
}
