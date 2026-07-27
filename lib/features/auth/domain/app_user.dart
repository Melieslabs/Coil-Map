enum UserRole { consumer, stylist }

extension UserRoleX on UserRole {
  String get dbValue => name; // matches Postgres enum literal

  static UserRole fromDb(String value) =>
      UserRole.values.firstWhere((r) => r.dbValue == value);
}

class AppUser {
  final String id;
  final String email;
  final UserRole role;
  final String? fullName;

  const AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.fullName,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        email: map['email'] as String,
        role: UserRoleX.fromDb(map['role'] as String),
        fullName: map['full_name'] as String?,
      );
}
