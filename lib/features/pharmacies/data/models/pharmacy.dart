/// Ağrı'nın ilçeleri; nöbetçi eczane filtresinde bu sırayla gösterilir.
enum District {
  merkez('Merkez'),
  diyadin('Diyadin'),
  dogubayazit('Doğubayazıt'),
  eleskirt('Eleşkirt'),
  hamur('Hamur'),
  patnos('Patnos'),
  taslicay('Taşlıçay'),
  tutak('Tutak');

  const District(this.label);

  final String label;
}

/// Nöbetçi eczane.
class Pharmacy {
  const Pharmacy({
    required this.name,
    required this.phone,
    required this.address,
    required this.district,
    required this.isOpen,
  });

  final String name;
  final String phone;
  final String address;
  final District district;
  final bool isOpen;
}

/// Bir güne ait nöbet listesi.
class DutyRoster {
  const DutyRoster({
    required this.date,
    required this.hours,
    required this.pharmacies,
  });

  final DateTime date;

  /// Nöbet saatleri, örnek: `18:00 – 08:00`
  final String hours;
  final List<Pharmacy> pharmacies;
}
