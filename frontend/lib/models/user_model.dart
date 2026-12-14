/// Domain model representing an OMS user account.
class UserModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String role; // Super Admin, Office Admin, Manager, Staff
  final String? officeId;
  final String officeName;
  final String status; // Active, Suspended
  final String? avatarUrl;
  final String? avatarPublicId;
  final bool emailNotifications;
  final bool autoBackup;
  final bool shiftReminders;
  final bool compactMode;
  final DateTime lastLogin;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.role,
    this.officeId,
    required this.officeName,
    required this.status,
    this.avatarUrl,
    this.avatarPublicId,
    this.emailNotifications = true,
    this.autoBackup = true,
    this.shiftReminders = true,
    this.compactMode = false,
    required this.lastLogin,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Staff',
      officeId: json['officeId']?.toString(),
      officeName: json['officeName']?.toString() ?? 'Headquarters (India)',
      status: json['status']?.toString() ?? 'Active',
      avatarUrl: json['avatarUrl']?.toString(),
      avatarPublicId: json['avatarPublicId']?.toString(),
      emailNotifications: json['emailNotifications'] as bool? ?? true,
      autoBackup: json['autoBackup'] as bool? ?? true,
      shiftReminders: json['shiftReminders'] as bool? ?? true,
      compactMode: json['compactMode'] as bool? ?? false,
      lastLogin: json['lastLogin'] != null
          ? DateTime.tryParse(json['lastLogin'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({String? password}) => {
        'fullName': fullName,
        'username': username,
        'email': email,
        if (password != null && password.isNotEmpty) 'password': password,
        'role': role,
        if (officeId != null) 'officeId': officeId,
        'officeName': officeName,
        'status': status,
      };

  UserModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? email,
    String? role,
    String? officeId,
    String? officeName,
    String? status,
    String? avatarUrl,
    String? avatarPublicId,
    bool? emailNotifications,
    bool? autoBackup,
    bool? shiftReminders,
    bool? compactMode,
    DateTime? lastLogin,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      officeId: officeId ?? this.officeId,
      officeName: officeName ?? this.officeName,
      status: status ?? this.status,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPublicId: avatarPublicId ?? this.avatarPublicId,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      autoBackup: autoBackup ?? this.autoBackup,
      shiftReminders: shiftReminders ?? this.shiftReminders,
      compactMode: compactMode ?? this.compactMode,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
