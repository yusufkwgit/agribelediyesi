/// Personelin yetkileri; API'deki rol adlarıyla eşleşir.
enum PanelRole {
  admin('Yonetici', 'Yönetici', 'Bütün bölümler ve kullanıcılar.'),
  press('Basin', 'Basın',
      'Haber, duyuru, ihale, vefat ve eczane gibi içerikler.'),
  whiteDesk('BeyazMasa', 'Beyaz Masa', 'Vatandaş talepleri.');

  const PanelRole(this.apiName, this.label, this.description);

  final String apiName;
  final String label;
  final String description;

  /// Panelin tanımadığı roller yok sayılır.
  static Set<PanelRole> parse(Object? json) => {
        for (final PanelRole role in values)
          if ((json! as List<dynamic>).contains(role.apiName)) role,
      };
}

/// Panele giriş yapmış personel.
///
/// Yetkiler yalnızca ekranı düzenler; asıl kontrolü API yapar.
class PanelUser {
  const PanelUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.roles,
    required this.mustChangePassword,
  });

  factory PanelUser.fromJson(Map<String, dynamic> json) => PanelUser(
        id: json['id'] as String,
        email: json['email'] as String,
        fullName: json['fullName'] as String,
        roles: PanelRole.parse(json['roles']),
        mustChangePassword: json['mustChangePassword'] as bool,
      );

  final String id;
  final String email;
  final String fullName;
  final Set<PanelRole> roles;

  /// Geçici şifreyle girildi; değiştirilene kadar API başka işleme izin vermez.
  final bool mustChangePassword;

  bool get canManageContent =>
      roles.contains(PanelRole.admin) || roles.contains(PanelRole.press);

  bool get canManageRequests =>
      roles.contains(PanelRole.admin) || roles.contains(PanelRole.whiteDesk);

  bool get canManageUsers => roles.contains(PanelRole.admin);

  bool get canViewAuditLogs => roles.contains(PanelRole.admin);
}
