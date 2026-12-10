/// Domain model representing an OMS user account.
class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String role; // Super Admin, Office Admin, Manager, Staff
  final String officeName;
  final String status; // Active, Suspended
  final DateTime lastLogin;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.role,
    required this.officeName,
    required this.status,
    required this.lastLogin,
  });

  UserModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? email,
    String? role,
    String? officeName,
    String? status,
    DateTime? lastLogin,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      officeName: officeName ?? this.officeName,
      status: status ?? this.status,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
