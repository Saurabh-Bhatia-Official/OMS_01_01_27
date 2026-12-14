import 'dart:typed_data';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/employee_model.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/models/user_model.dart';

class AuthResult {
  final String token;
  final UserModel user;

  const AuthResult({required this.token, required this.user});
}

/// Typed API client service communicating with the Spring Boot OMS backend.
class OmsApiService {
  final ApiClient client;

  OmsApiService(this.client);

  // ---------------- Auth & Onboarding ----------------

  Future<AuthResult> login({
    required String username,
    required String password,
    String? loginType,
  }) async {
    final data = await client.post('/auth/login', body: {
      'username': username.trim(),
      'password': password,
      if (loginType != null) 'loginType': loginType,
    }) as Map<String, dynamic>;

    final token = data['token']?.toString() ?? '';
    await client.setToken(token);
    return AuthResult(
      token: token,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<AuthResult> registerSuperAdmin({
    required String fullName,
    required String username,
    required String email,
    required String password,
    String? officeId,
    String? officeName,
  }) async {
    final data = await client.post('/auth/register-super-admin', body: {
      'fullName': fullName.trim(),
      'username': username.trim(),
      'email': email.trim(),
      'password': password,
      if (officeId != null) 'officeId': officeId,
      if (officeName != null) 'officeName': officeName,
    }) as Map<String, dynamic>;

    final token = data['token']?.toString() ?? '';
    await client.setToken(token);
    return AuthResult(
      token: token,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<OfficeModel> createOfficeAccount({
    required String name,
    required String location,
    required String managerName,
    required String email,
    required String phone,
    required String type,
  }) async {
    final data = await client.post('/auth/create-office-account', body: {
      'name': name.trim(),
      'location': location.trim(),
      'managerName': managerName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'type': type,
    }) as Map<String, dynamic>;
    return OfficeModel.fromJson(data);
  }

  Future<OfficeModel> verifyOfficeCode(String code) async {
    final clean = code.replaceAll(RegExp(r'[\s\-]'), '');
    final data = await client.post('/auth/verify-office-code', body: {
      'code': clean,
    }) as Map<String, dynamic>;
    return OfficeModel.fromJson(data['office'] as Map<String, dynamic>);
  }

  Future<UserModel> getCurrentUser() async {
    final data = await client.get('/auth/me') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<Map<String, dynamic>> updatePreferences({
    bool? emailNotifications,
    bool? autoBackup,
    bool? shiftReminders,
    bool? compactMode,
  }) async {
    final data = await client.patch('/auth/preferences', body: {
      if (emailNotifications != null) 'emailNotifications': emailNotifications,
      if (autoBackup != null) 'autoBackup': autoBackup,
      if (shiftReminders != null) 'shiftReminders': shiftReminders,
      if (compactMode != null) 'compactMode': compactMode,
    });
    return (data as Map<String, dynamic>?) ?? {};
  }

  Future<String> forgotPassword(String email) async {
    final data = await client.post('/auth/forgot-password', body: {
      'email': email.trim(),
    });
    return data?.toString() ?? 'Password reset request processed.';
  }

  // ---------------- Offices ----------------

  Future<List<OfficeModel>> listOffices({
    String? search,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    final data = await client.get('/offices', queryParams: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status.isNotEmpty) 'status': status,
      'page': '$page',
      'size': '$size',
    }) as Map<String, dynamic>;

    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => OfficeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<OfficeModel>> listSelectableOffices() async {
    final data = await client.get('/offices/selectable') as List<dynamic>;
    return data
        .map((e) => OfficeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OfficeModel> createOffice(OfficeModel office) async {
    final data =
        await client.post('/offices', body: office.toJson()) as Map<String, dynamic>;
    return OfficeModel.fromJson(data);
  }

  Future<OfficeModel> updateOffice(OfficeModel office) async {
    final data = await client.put('/offices/${office.id}', body: office.toJson())
        as Map<String, dynamic>;
    return OfficeModel.fromJson(data);
  }

  Future<void> deleteOffice(String id) async {
    await client.delete('/offices/$id');
  }

  Future<OfficeModel> uploadOfficeLogo(
      String id, Uint8List bytes, String filename) async {
    final data = await client.uploadMultipart(
      '/offices/$id/logo',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;
    return OfficeModel.fromJson(data);
  }

  Future<OfficeModel> deleteOfficeLogo(String id) async {
    final data = await client.delete('/offices/$id/logo') as Map<String, dynamic>;
    return OfficeModel.fromJson(data);
  }

  // ---------------- Users ----------------

  Future<List<UserModel>> listUsers({
    String? search,
    String? role,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    final data = await client.get('/users', queryParams: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (role != null && role.isNotEmpty) 'role': role,
      if (status != null && status.isNotEmpty) 'status': status,
      'page': '$page',
      'size': '$size',
    }) as Map<String, dynamic>;

    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserModel> createUser(UserModel user, {String? password}) async {
    final data = await client.post('/users', body: user.toJson(password: password))
        as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateUser(UserModel user, {String? password}) async {
    final data = await client.put('/users/${user.id}',
        body: user.toJson(password: password)) as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<void> deleteUser(String id) async {
    await client.delete('/users/$id');
  }

  Future<UserModel> uploadUserAvatar(
      String id, Uint8List bytes, String filename) async {
    final data = await client.uploadMultipart(
      '/users/$id/avatar',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> deleteUserAvatar(String id) async {
    final data = await client.delete('/users/$id/avatar') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  // ---------------- Employees ----------------

  Future<List<EmployeeModel>> listEmployees({
    String? officeId,
    String? search,
    String? department,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    final data = await client.get('/employees', queryParams: {
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
      if (search != null && search.isNotEmpty) 'search': search,
      if (department != null && department.isNotEmpty) 'department': department,
      if (status != null && status.isNotEmpty) 'status': status,
      'page': '$page',
      'size': '$size',
    }) as Map<String, dynamic>;

    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => EmployeeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<String>> listDepartments({String? officeId}) async {
    final data = await client.get('/employees/departments', queryParams: {
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as List<dynamic>;
    return data.map((e) => e.toString()).toList();
  }

  Future<EmployeeModel> createEmployee(EmployeeModel employee) async {
    final data = await client.post('/employees', body: employee.toJson())
        as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  Future<EmployeeModel> updateEmployee(EmployeeModel employee) async {
    final data = await client.put('/employees/${employee.id}',
        body: employee.toJson()) as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  Future<void> deleteEmployee(String id) async {
    await client.delete('/employees/$id');
  }

  Future<EmployeeModel> uploadEmployeePhoto(
      String id, Uint8List bytes, String filename) async {
    final data = await client.uploadMultipart(
      '/employees/$id/photo',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  Future<EmployeeModel> deleteEmployeePhoto(String id) async {
    final data =
        await client.delete('/employees/$id/photo') as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  Future<EmployeeModel> uploadEmployeeDocument(
      String id, Uint8List bytes, String filename) async {
    final data = await client.uploadMultipart(
      '/employees/$id/document',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  Future<EmployeeModel> deleteEmployeeDocument(String id) async {
    final data =
        await client.delete('/employees/$id/document') as Map<String, dynamic>;
    return EmployeeModel.fromJson(data);
  }

  // ---------------- Office Ops (Employee Portal) ----------------

  Future<OfficeDashboardSummaryModel> getOfficeDashboard({String? officeId}) async {
    final data = await client.get('/office-ops/dashboard', queryParams: {
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as Map<String, dynamic>;
    return OfficeDashboardSummaryModel.fromJson(data);
  }

  Future<AttendanceModel> checkIn({String? officeId}) async {
    final data = await client.post('/office-ops/attendance/check-in', queryParams: {
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as Map<String, dynamic>;
    return AttendanceModel.fromJson(data);
  }

  Future<AttendanceModel> checkOut({String? officeId}) async {
    final data = await client.post('/office-ops/attendance/check-out', queryParams: {
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as Map<String, dynamic>;
    return AttendanceModel.fromJson(data);
  }

  Future<List<AttendanceModel>> listAttendance() async {
    final data = await client.get('/office-ops/attendance') as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<LeaveRequestModel>> listLeaves() async {
    final data = await client.get('/office-ops/leaves') as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => LeaveRequestModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LeaveRequestModel> applyLeave({
    required String officeId,
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
  }) async {
    final data = await client.post('/office-ops/leaves', body: {
      'officeId': officeId,
      'leaveType': leaveType,
      'startDate': startDate.toIso8601String().split('T').first,
      'endDate': endDate.toIso8601String().split('T').first,
      'reason': reason.trim(),
    }) as Map<String, dynamic>;
    return LeaveRequestModel.fromJson(data);
  }

  Future<LeaveRequestModel> uploadLeaveAttachment(
      String leaveId, Uint8List bytes, String filename) async {
    final data = await client.uploadMultipart(
      '/office-ops/leaves/$leaveId/attachment',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;
    return LeaveRequestModel.fromJson(data);
  }

  Future<OfficeTaskModel> createTask({
    required String officeId,
    required String title,
    String? description,
    String priority = 'Medium',
  }) async {
    final data = await client.post('/office-ops/tasks', body: {
      'officeId': officeId,
      'title': title.trim(),
      if (description != null && description.isNotEmpty)
        'description': description.trim(),
      'priority': priority,
    }) as Map<String, dynamic>;
    return OfficeTaskModel.fromJson(data);
  }

  Future<OfficeTaskModel> updateTaskStatus(String taskId, String status) async {
    final data = await client.patch('/office-ops/tasks/$taskId/status',
        body: {'status': status}) as Map<String, dynamic>;
    return OfficeTaskModel.fromJson(data);
  }

  // ---------------- Dashboard, Activities & Reports ----------------

  Future<SuperAdminDashboardModel> getSuperAdminDashboard() async {
    final data =
        await client.get('/dashboard/super-admin') as Map<String, dynamic>;
    return SuperAdminDashboardModel.fromJson(data);
  }

  Future<List<ActivityModel>> listActivities({
    String scope = 'SUPER_ADMIN',
    String? officeId,
  }) async {
    final data = await client.get('/activities', queryParams: {
      'scope': scope,
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => ActivityModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReportsSummaryModel> getReportsSummary({
    required bool superAdmin,
    required String period,
    String? officeId,
  }) async {
    final data = await client.get('/reports/summary', queryParams: {
      'superAdmin': '$superAdmin',
      'period': period,
      if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
    }) as Map<String, dynamic>;
    return ReportsSummaryModel.fromJson(data);
  }

  Future<Uint8List> exportReportCsv({
    required String title,
    required String period,
    required bool superAdmin,
  }) async {
    return client.getBytes('/reports/export', queryParams: {
      'title': title,
      'period': period,
      'superAdmin': '$superAdmin',
    });
  }
}
