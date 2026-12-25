import '../models/transport_card.dart';

/// Ulaşım kartı verisine erişim sözleşmesi.
abstract interface class TransportRepository {
  /// Kart bulunamazsa `null` döner. [number] boşluksuz kart numarasıdır.
  Future<TransportCard?> fetchCard(String number);
}

/// Örnek kart bilgilerini döndüren sahte veri kaynağı. Buradaki tutar ve
/// hareketler gerçek değildir.
class MockTransportRepository implements TransportRepository {
  const MockTransportRepository();

  /// Bakiye sorgulamada denenebilecek örnek kart.
  static const String sampleCardNumber = '040012345678';

  static final TransportCard _card = TransportCard(
    number: sampleCardNumber,
    balanceKurus: 18650,
    transactions: [
      CardTransaction(
        id: 'h5',
        type: CardTransactionType.boarding,
        description: 'A2 Merkez - Üniversite',
        date: DateTime(2026, 12, 18, 8, 15),
        amountKurus: 1500,
      ),
      CardTransaction(
        id: 'h4',
        type: CardTransactionType.topUp,
        description: 'Kent Meydanı Dolum Noktası',
        date: DateTime(2026, 12, 17, 17, 40),
        amountKurus: 20000,
      ),
      CardTransaction(
        id: 'h3',
        type: CardTransactionType.boarding,
        description: 'A1 Merkez - Otogar',
        date: DateTime(2026, 12, 17, 9, 5),
        amountKurus: 1500,
      ),
      CardTransaction(
        id: 'h2',
        type: CardTransactionType.boarding,
        description: 'A3 Merkez - Hastane',
        date: DateTime(2026, 12, 16, 13, 20),
        amountKurus: 1500,
      ),
    ],
  );

  @override
  Future<TransportCard?> fetchCard(String number) async =>
      number == _card.number ? _card : null;
}
