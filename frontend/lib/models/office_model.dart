/// Domain model representing an office/branch in OMS.
class OfficeModel {
  final String id;
  final String name;
  final String code;
  final String location;
  final String managerName;
  final String email;
  final String phone;
  final int userCount;
  final int employeeCount;
  final String status; // Active, Inactive
  final String type; // Headquarters, Branch, Regional
  final DateTime createdAt;

  const OfficeModel({
    required this.id,
    required this.name,
    required this.code,
    required this.location,
    required this.managerName,
    required this.email,
    required this.phone,
    required this.userCount,
    required this.employeeCount,
    required this.status,
    required this.type,
    required this.createdAt,
  });

  OfficeModel copyWith({
    String? id,
    String? name,
    String? code,
    String? location,
    String? managerName,
    String? email,
    String? phone,
    int? userCount,
    int? employeeCount,
    String? status,
    String? type,
    DateTime? createdAt,
  }) {
    return OfficeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      location: location ?? this.location,
      managerName: managerName ?? this.managerName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      userCount: userCount ?? this.userCount,
      employeeCount: employeeCount ?? this.employeeCount,
      status: status ?? this.status,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
