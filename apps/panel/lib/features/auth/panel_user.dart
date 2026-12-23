/// Panele giriş yapmış personel.
class PanelUser {
  const PanelUser({
    required this.email,
    required this.fullName,
    required this.roles,
  });

  factory PanelUser.fromJson(Map<String, dynamic> json) => PanelUser(
        email: json['email'] as String,
        fullName: json['fullName'] as String,
        roles: {...(json['roles'] as List<dynamic>).cast<String>()},
      );

  final String email;
  final String fullName;
  final Set<String> roles;

  /// Yalnızca ekranı düzenler; asıl yetki kontrolünü API yapar.
  bool get canManageContent =>
      roles.contains('Yonetici') || roles.contains('Basin');
}
