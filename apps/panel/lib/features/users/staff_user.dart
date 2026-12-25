import '../auth/panel_user.dart';

/// Yönetim ekranındaki kullanıcı kaydı.
class StaffUser {
  const StaffUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.roles,
    required this.isActive,
    required this.mustChangePassword,
  });

  factory StaffUser.fromJson(Map<String, dynamic> json) => StaffUser(
        id: json['id'] as String,
        email: json['email'] as String,
        fullName: json['fullName'] as String,
        roles: PanelRole.parse(json['roles']),
        isActive: json['isActive'] as bool,
        mustChangePassword: json['mustChangePassword'] as bool,
      );

  final String id;
  final String email;
  final String fullName;
  final Set<PanelRole> roles;
  final bool isActive;

  /// Geçici şifresini henüz değiştirmedi.
  final bool mustChangePassword;
}

typedef StaffUserDraft = ({
  String fullName,
  String email,
  Set<PanelRole> roles,
  bool isActive,
});
