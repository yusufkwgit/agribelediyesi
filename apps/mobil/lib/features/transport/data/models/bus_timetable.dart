/// Sefer saatlerinin ayrıldığı gün türleri.
enum ServiceDay {
  weekday('Hafta İçi'),
  weekend('Hafta Sonu');

  const ServiceDay(this.label);

  final String label;
}

/// Bir hattın ilk duraktan kalkış saatleri (`HH:mm`).
class BusTimetable {
  const BusTimetable({required this.weekday, required this.weekend});

  factory BusTimetable.fromJson(Map<String, dynamic> json) => BusTimetable(
        weekday: (json['weekday']! as List<dynamic>).cast<String>(),
        weekend: (json['weekend']! as List<dynamic>).cast<String>(),
      );

  final List<String> weekday;
  final List<String> weekend;

  List<String> departuresOn(ServiceDay day) => switch (day) {
        ServiceDay.weekday => weekday,
        ServiceDay.weekend => weekend,
      };

  Map<String, dynamic> toJson() => {'weekday': weekday, 'weekend': weekend};
}
