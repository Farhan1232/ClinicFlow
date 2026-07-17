import 'token_status.dart';

/// A staff user profile (PRD §17 `users`). Role controls which dashboard loads
/// after login (PRD §7).
class AppUser {
  final String uid;
  final String name;
  final String email;
  final UserRole role;

  /// For doctor accounts, the linked `doctors/{id}` document id.
  final String? doctorId;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.doctorId,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role.wire,
        if (doctorId != null) 'doctorId': doctorId,
      };

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: UserRole.fromWire(map['role'] as String?),
      doctorId: map['doctorId'] as String?,
    );
  }
}
