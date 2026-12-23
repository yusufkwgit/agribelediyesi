/// Ulaşım kartı hareket türü.
enum CardTransactionType { boarding, topUp }

/// Karttaki tek bir biniş veya yükleme hareketi.
class CardTransaction {
  const CardTransaction({
    required this.id,
    required this.type,
    required this.description,
    required this.date,
    required this.amountKurus,
  });

  factory CardTransaction.fromJson(Map<String, dynamic> json) =>
      CardTransaction(
        id: json['id']! as String,
        type: CardTransactionType.values.byName(json['type']! as String),
        description: json['description']! as String,
        date: DateTime.parse(json['date']! as String),
        amountKurus: json['amountKurus']! as int,
      );

  final String id;
  final CardTransactionType type;
  final String description;
  final DateTime date;

  /// Her zaman pozitif tutar; yönü [type] belirler.
  final int amountKurus;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'description': description,
        'date': date.toIso8601String(),
        'amountKurus': amountKurus,
      };
}

/// Ulaşım kartının bakiyesi ve son hareketleri.
class TransportCard {
  const TransportCard({
    required this.number,
    required this.balanceKurus,
    required this.transactions,
  });

  factory TransportCard.fromJson(Map<String, dynamic> json) => TransportCard(
        number: json['number']! as String,
        balanceKurus: json['balanceKurus']! as int,
        transactions: [
          for (final Object? item in json['transactions']! as List<dynamic>)
            CardTransaction.fromJson(item! as Map<String, dynamic>),
        ],
      );

  /// Kart numarasındaki hane sayısı.
  static const int numberLength = 12;

  static final RegExp _groupBoundary = RegExp(r'(?<=^(\d{4})+)(?=\d)');

  /// Boşluksuz kart numarası.
  final String number;

  /// Kuruş cinsinden bakiye (ondalık yuvarlama hatası olmaması için).
  final int balanceKurus;

  /// Yeniden eskiye sıralı hareketler.
  final List<CardTransaction> transactions;

  /// Örnek: `040012345678` → `0400 1234 5678`
  static String formatNumber(String number) =>
      number.replaceAll(_groupBoundary, ' ');

  Map<String, dynamic> toJson() => {
        'number': number,
        'balanceKurus': balanceKurus,
        'transactions': [
          for (final CardTransaction item in transactions) item.toJson(),
        ],
      };
}
