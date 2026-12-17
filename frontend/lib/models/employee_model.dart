/// Domain model representing an employee record within an office.
class EmployeeModel {
  final String id;
  final String employeeCode;
  final String fullName;
  final String designation;
  final String department;
  final String email;
  final String phone;
  final String shift; // Morning (09:00-17:00), General, Night
  final String status; // Active, On Leave, Inactive
  final String officeId;
  final String? officeName;
  final String? photoUrl;
  final String? photoPublicId;
  final String? documentUrl;
  final String? documentPublicId;
  final String? documentName;
  final String? reportingManagerId;
  final String? reportingManagerName;

  const EmployeeModel({
    required this.id,
    required this.employeeCode,
    required this.fullName,
    required this.designation,
    required this.department,
    required this.email,
    required this.phone,
    required this.shift,
    required this.status,
    required this.officeId,
    this.officeName,
    this.photoUrl,
    this.photoPublicId,
    this.documentUrl,
    this.documentPublicId,
    this.documentName,
    this.reportingManagerId,
    this.reportingManagerName,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: json['id']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      shift: json['shift']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Active',
      officeId: json['officeId']?.toString() ?? '',
      officeName: json['officeName']?.toString(),
      photoUrl: json['photoUrl']?.toString(),
      photoPublicId: json['photoPublicId']?.toString(),
      documentUrl: json['documentUrl']?.toString(),
      documentPublicId: json['documentPublicId']?.toString(),
      documentName: json['documentName']?.toString(),
      reportingManagerId: json['reportingManagerId']?.toString(),
      reportingManagerName: json['reportingManagerName']?.toString(),
    );
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'employeeCode': employeeCode,
      'fullName': fullName,
      'designation': designation,
      'department': department,
      'email': email,
      'phone': phone,
      'shift': shift,
      'status': status,
      'officeId': officeId,
      if (reportingManagerId != null && reportingManagerId!.isNotEmpty)
        'reportingManagerId': reportingManagerId,
      if (reportingManagerName != null && reportingManagerName!.isNotEmpty)
        'reportingManagerName': reportingManagerName,
    };
  }

  EmployeeModel copyWith({
    String? id,
    String? employeeCode,
    String? fullName,
    String? designation,
    String? department,
    String? email,
    String? phone,
    String? shift,
    String? status,
    String? officeId,
    String? officeName,
    String? photoUrl,
    String? photoPublicId,
    String? documentUrl,
    String? documentPublicId,
    String? documentName,
    String? reportingManagerId,
    String? reportingManagerName,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      employeeCode: employeeCode ?? this.employeeCode,
      fullName: fullName ?? this.fullName,
      designation: designation ?? this.designation,
      department: department ?? this.department,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      shift: shift ?? this.shift,
      status: status ?? this.status,
      officeId: officeId ?? this.officeId,
      officeName: officeName ?? this.officeName,
      photoUrl: photoUrl ?? this.photoUrl,
      photoPublicId: photoPublicId ?? this.photoPublicId,
      documentUrl: documentUrl ?? this.documentUrl,
      documentPublicId: documentPublicId ?? this.documentPublicId,
      documentName: documentName ?? this.documentName,
      reportingManagerId: reportingManagerId ?? this.reportingManagerId,
      reportingManagerName: reportingManagerName ?? this.reportingManagerName,
    );
  }
}
