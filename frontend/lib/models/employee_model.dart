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
  });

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
    );
  }
}
