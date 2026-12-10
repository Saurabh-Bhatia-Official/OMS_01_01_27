import 'package:flutter/foundation.dart';
import 'package:oms_frontend/data/mock_data.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/employee_model.dart';

/// Manages employees, office dashboard metrics, and office activity feed.
class EmployeeProvider extends ChangeNotifier {
  List<EmployeeModel> _employees = MockData.initialEmployees();
  List<ActivityModel> _activities = MockData.initialOfficeActivities();
  String _searchQuery = '';
  String _departmentFilter = 'All';
  String _statusFilter = 'All';

  // Offset so initial Total Employees matches reference image (3,240 + 10 = 3,250)
  static const int _baseAdditionalEmployees = 3240;

  List<EmployeeModel> get employees => List.unmodifiable(_employees);
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  String get searchQuery => _searchQuery;
  String get departmentFilter => _departmentFilter;
  String get statusFilter => _statusFilter;

  /// Dynamically updates from 3,250 when employees are added or deleted.
  int get totalEmployeesCount => _baseAdditionalEmployees + _employees.length;
  int get meetingsShiftsCount => 820;
  int get reportsCount => 560;
  int get activeUsersCount => 120;

  List<String> get departments {
    final set = <String>{'All'};
    for (final emp in _employees) {
      set.add(emp.department);
    }
    return set.toList();
  }

  List<EmployeeModel> get filteredEmployees {
    final q = _searchQuery.trim().toLowerCase();
    return _employees.where((emp) {
      final matchesSearch = q.isEmpty ||
          emp.fullName.toLowerCase().contains(q) ||
          emp.employeeCode.toLowerCase().contains(q) ||
          emp.designation.toLowerCase().contains(q) ||
          emp.email.toLowerCase().contains(q) ||
          emp.department.toLowerCase().contains(q);
      final matchesDept = _departmentFilter == 'All' ||
          emp.department == _departmentFilter;
      final matchesStatus =
          _statusFilter == 'All' || emp.status == _statusFilter;
      return matchesSearch && matchesDept && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setDepartmentFilter(String dept) {
    _departmentFilter = dept;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _departmentFilter = 'All';
    _statusFilter = 'All';
    notifyListeners();
  }

  void addEmployee(EmployeeModel employee) {
    _employees = [employee, ..._employees];
    _logOfficeActivity(
      title: 'Employee onboarded',
      subtitle: '${employee.fullName} joined ${employee.department}',
      actor: 'Office Admin',
      category: ActivityCategory.employee,
    );
    notifyListeners();
  }

  void updateEmployee(EmployeeModel updated) {
    _employees =
        _employees.map((e) => e.id == updated.id ? updated : e).toList();
    _logOfficeActivity(
      title: 'Employee record updated',
      subtitle: '${updated.fullName} (${updated.designation})',
      actor: 'Office Admin',
      category: ActivityCategory.employee,
    );
    notifyListeners();
  }

  void deleteEmployee(String id) {
    final removed = _employees.where((e) => e.id == id).firstOrNull;
    _employees = _employees.where((e) => e.id != id).toList();
    if (removed != null) {
      _logOfficeActivity(
        title: 'Employee record removed',
        subtitle: '${removed.fullName} (${removed.employeeCode}) removed',
        actor: 'Office Admin',
        category: ActivityCategory.employee,
      );
    }
    notifyListeners();
  }

  void logReportExport(String reportTitle) {
    _logOfficeActivity(
      title: 'Report exported',
      subtitle: reportTitle,
      actor: 'Office User',
      category: ActivityCategory.report,
    );
    notifyListeners();
  }

  void _logOfficeActivity({
    required String title,
    required String subtitle,
    required String actor,
    required ActivityCategory category,
  }) {
    final entry = ActivityModel(
      id: 'oact-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      subtitle: subtitle,
      actor: actor,
      category: category,
      timestamp: DateTime.now(),
    );
    _activities = [entry, ..._activities];
  }

  void resetMockData() {
    _employees = MockData.initialEmployees();
    _activities = MockData.initialOfficeActivities();
    clearFilters();
    notifyListeners();
  }
}
