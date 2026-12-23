import '../models/citizen_request.dart';

/// Beyaz Masa taleplerine erişim sözleşmesi.
abstract interface class WhiteDeskRepository {
  /// Kullanıcının taleplerini yeniden eskiye sıralı döndürür.
  Future<List<CitizenRequest>> fetchRequests();

  /// Talebi kaydeder ve takip numarası verilmiş halini döndürür.
  Future<CitizenRequest> submit(RequestDetails details);
}

/// Talepleri yalnızca bellekte tutan sahte veri kaynağı. Hiçbir bilgi cihaz
/// dışına gönderilmez; uygulama kapanınca girilen talepler silinir.
class MockWhiteDeskRepository implements WhiteDeskRepository {
  final List<CitizenRequest> _requests = [
    CitizenRequest(
      trackingNumber: 'BM-2026-0002',
      createdAt: DateTime(2026, 12, 18, 10, 30),
      status: RequestStatus.inReview,
      details: const RequestDetails(
        category: RequestCategory.lighting,
        neighborhood: 'Abide Mahallesi',
        address: 'Okul karşısındaki sokak',
        description: 'Sokak lambası üç gündür yanmıyor.',
        fullName: 'Örnek Vatandaş',
        phone: '0500 000 00 00',
      ),
    ),
    CitizenRequest(
      trackingNumber: 'BM-2026-0001',
      createdAt: DateTime(2026, 12, 10, 14, 5),
      status: RequestStatus.resolved,
      details: const RequestDetails(
        category: RequestCategory.road,
        neighborhood: '100. Yıl Mahallesi',
        address: 'Park girişi',
        description: 'Kaldırım taşları yerinden çıkmış.',
        fullName: 'Örnek Vatandaş',
        phone: '0500 000 00 00',
      ),
    ),
  ];

  @override
  Future<List<CitizenRequest>> fetchRequests() async =>
      List.unmodifiable(_requests);

  @override
  Future<CitizenRequest> submit(RequestDetails details) async {
    final DateTime now = DateTime.now();
    final String order = '${_requests.length + 1}'.padLeft(4, '0');
    final CitizenRequest request = CitizenRequest(
      trackingNumber: 'BM-${now.year}-$order',
      createdAt: now,
      status: RequestStatus.received,
      details: details,
    );
    _requests.insert(0, request);
    return request;
  }
}
