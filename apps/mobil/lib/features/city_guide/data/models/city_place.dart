/// Mahalle kaydı.
class CityPlace {
  const CityPlace({required this.name, this.population});

  factory CityPlace.fromJson(Map<String, dynamic> json) => CityPlace(
        name: json['name'] as String,
        population: json['population'] as int?,
      );

  final String name;

  /// Kaynakta nüfus verisi yoksa `null`.
  final int? population;

  Map<String, dynamic> toJson() => {'name': name, 'population': population};
}
