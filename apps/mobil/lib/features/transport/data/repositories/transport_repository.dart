import '../models/bus_line.dart';
import '../models/bus_timetable.dart';
import '../models/transport_card.dart';

/// Şehir içi ulaşım verisine erişim sözleşmesi.
abstract interface class TransportRepository {
  Future<List<BusLine>> fetchLines();

  /// Hat bulunamazsa `null` döner.
  Future<BusLine?> fetchLine(String id);

  /// Kart bulunamazsa `null` döner. [number] boşluksuz kart numarasıdır.
  Future<TransportCard?> fetchCard(String number);
}

/// Örnek hat, sefer ve kart bilgilerini döndüren sahte veri kaynağı. Buradaki
/// güzergâh, saat ve tutarlar gerçek belediye verisi değildir.
class MockTransportRepository implements TransportRepository {
  const MockTransportRepository();

  /// Bakiye sorgulamada denenebilecek örnek kart.
  static const String sampleCardNumber = '040012345678';

  static final List<BusLine> _lines = [
    _line(
      code: 'A1',
      name: 'Merkez - Otogar',
      durationMinutes: 20,
      stops: [
        'Kent Meydanı',
        'Cumhuriyet Caddesi',
        'Belediye',
        'Sanayi Kavşağı',
        'Otogar',
      ],
      weekday: _every(20, from: 6 * 60 + 30, to: 22 * 60 + 30),
      weekend: _every(30, from: 7 * 60, to: 22 * 60),
    ),
    _line(
      code: 'A2',
      name: 'Merkez - Üniversite',
      durationMinutes: 25,
      stops: [
        'Kent Meydanı',
        'Cumhuriyet Caddesi',
        'Valilik',
        'Öğrenci Yurtları',
        'Fen Edebiyat Fakültesi',
        'Üniversite Kampüsü',
      ],
      weekday: _every(15, from: 7 * 60, to: 22 * 60),
      weekend: _every(40, from: 8 * 60, to: 21 * 60 + 20),
    ),
    _line(
      code: 'A3',
      name: 'Merkez - Hastane',
      durationMinutes: 18,
      stops: [
        'Kent Meydanı',
        'Belediye',
        'Halk Pazarı',
        'Aile Sağlığı Merkezi',
        'Devlet Hastanesi',
      ],
      weekday: _every(20, from: 6 * 60 + 40, to: 21 * 60),
      weekend: _every(30, from: 7 * 60 + 30, to: 20 * 60 + 30),
    ),
    _line(
      code: 'A4',
      name: 'Merkez - TOKİ',
      durationMinutes: 30,
      stops: [
        'Kent Meydanı',
        'Kağızman Caddesi',
        'Fırat Mahallesi',
        'TOKİ Girişi',
        'TOKİ Konutları',
      ],
      weekday: _every(30, from: 6 * 60 + 30, to: 22 * 60),
      weekend: _every(45, from: 7 * 60 + 30, to: 21 * 60),
    ),
    _line(
      code: 'A5',
      name: 'Merkez - Havalimanı',
      durationMinutes: 35,
      stops: [
        'Kent Meydanı',
        'Valilik',
        'Otogar',
        'Çevre Yolu Kavşağı',
        'Ahmed-i Hani Havalimanı',
      ],
      weekday: ['07:30', '10:00', '12:30', '15:00', '17:30', '20:00'],
      weekend: ['08:00', '11:30', '15:00', '18:30'],
    ),
  ];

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
  Future<List<BusLine>> fetchLines() async => _lines;

  @override
  Future<BusLine?> fetchLine(String id) async {
    for (final BusLine line in _lines) {
      if (line.id == id) return line;
    }
    return null;
  }

  @override
  Future<TransportCard?> fetchCard(String number) async =>
      number == _card.number ? _card : null;

  static BusLine _line({
    required String code,
    required String name,
    required int durationMinutes,
    required List<String> stops,
    required List<String> weekday,
    required List<String> weekend,
  }) {
    final String id = code.toLowerCase();
    return BusLine(
      id: id,
      code: code,
      name: name,
      durationMinutes: durationMinutes,
      stops: [
        for (final (int index, String stop) in stops.indexed)
          BusStop(id: '$id-${index + 1}', name: stop),
      ],
      timetable: BusTimetable(weekday: weekday, weekend: weekend),
    );
  }

  /// Gün içindeki dakikalar arasında [interval] aralıklı saatler üretir.
  static List<String> _every(
    int interval, {
    required int from,
    required int to,
  }) =>
      [
        for (int minute = from; minute <= to; minute += interval)
          '${'${minute ~/ 60}'.padLeft(2, '0')}:'
              '${'${minute % 60}'.padLeft(2, '0')}',
      ];
}
