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
  final String? logoUrl;
  final String? logoPublicId;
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
    this.logoUrl,
    this.logoPublicId,
    required this.createdAt,
  });

  factory OfficeModel.fromJson(Map<String, dynamic> json) {
    return OfficeModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      managerName: json['managerName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
      employeeCount: (json['employeeCount'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'Active',
      type: json['type']?.toString() ?? 'Branch',
      logoUrl: json['logoUrl']?.toString(),
      logoPublicId: json['logoPublicId']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'code': code,
        'location': location,
        'managerName': managerName,
        'email': email,
        'phone': phone,
        'status': status,
        'type': type,
        'userCount': userCount,
        'employeeCount': employeeCount,
      };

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
    String? logoUrl,
    String? logoPublicId,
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
      logoUrl: logoUrl ?? this.logoUrl,
      logoPublicId: logoPublicId ?? this.logoPublicId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
