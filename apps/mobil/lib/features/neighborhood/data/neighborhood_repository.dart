import 'package:agri_ortak/agri_ortak.dart';

/// Bütün mahallelerin güncel yol durumu, su kesintileri ve kış uyarıları.
typedef CityStatus = ({
  List<RoadStatus> roads,
  List<NeighborhoodNotice> notices,
});

abstract interface class NeighborhoodRepository {
  Future<CityStatus> fetchStatus();
}

/// Durumu belediye API'sinden okur. Seçilen mahalle sunucuya gönderilmez.
class ApiNeighborhoodRepository implements NeighborhoodRepository {
  const ApiNeighborhoodRepository(this._api);

  final ApiClient _api;

  @override
  Future<CityStatus> fetchStatus() async {
    final Map<String, dynamic> json = await _api.send(
      'GET',
      '/api/neighborhoods/status',
    ) as Map<String, dynamic>;
    return (
      roads: [
        for (final Object? item in json['roads'] as List<dynamic>)
          RoadStatus.fromJson(item! as Map<String, dynamic>),
      ],
      notices: [
        for (final Object? item in json['notices'] as List<dynamic>)
          NeighborhoodNotice.fromJson(item! as Map<String, dynamic>),
      ],
    );
  }
}

/// Testlerde kullanılan uydurma kayıtlar.
class MockNeighborhoodRepository implements NeighborhoodRepository {
  const MockNeighborhoodRepository();

  @override
  Future<CityStatus> fetchStatus() async {
    final DateTime now = TurkeyTime.now();
    RoadStatus road(String name, RoadState state, [String? note]) => RoadStatus(
          neighborhood: name,
          state: state,
          note: note,
          updatedAt: now,
          validUntil: now.add(const Duration(hours: 12)),
        );
    return (
      roads: [
        road('Fatih Mahallesi', RoadState.working, 'Ana cadde temizleniyor.'),
        road('Fırat Mahallesi', RoadState.open),
      ],
      notices: [
        NeighborhoodNotice(
          id: '1',
          kind: NoticeKind.waterCut,
          message: 'Ana hat arızası nedeniyle su verilemiyor.',
          isCityWide: false,
          neighborhoods: const ['Fatih Mahallesi'],
          startsAt: now.subtract(const Duration(hours: 1)),
          endsAt: now.add(const Duration(hours: 3)),
          visibleUntil: now.add(const Duration(hours: 9)),
          updatedAt: now,
        ),
        NeighborhoodNotice(
          id: '2',
          kind: NoticeKind.winter,
          message: 'Gece don bekleniyor, su sayacınızı koruyun.',
          isCityWide: true,
          neighborhoods: const [],
          startsAt: now.subtract(const Duration(hours: 1)),
          endsAt: now.add(const Duration(hours: 20)),
          visibleUntil: now.add(const Duration(hours: 20)),
          updatedAt: now,
        ),
      ],
    );
  }
}
