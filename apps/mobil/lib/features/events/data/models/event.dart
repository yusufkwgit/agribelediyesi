/// Belediye etkinliği.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.type,
    required this.startsAt,
    required this.venue,
    this.imageAsset,
  });

  final String id;
  final String title;

  /// Kartta etiket olarak gösterilen tür (ör. "Panel").
  final String type;
  final DateTime startsAt;
  final String venue;
  final String? imageAsset;
}
