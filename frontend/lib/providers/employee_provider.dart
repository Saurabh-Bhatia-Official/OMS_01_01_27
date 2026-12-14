import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/employee_model.dart';

/// Manages employees and Cloudinary employee photo/document uploads via Spring Boot APIs.
class EmployeeProvider extends ChangeNotifier {
  final OmsApiService api;

  EmployeeProvider(this.api);

  List<EmployeeModel> _employees = [];
  List<ActivityModel> _activities = [];
  String _searchQuery = '';
  String _departmentFilter = 'All';
  String _statusFilter = 'All';
  bool _isLoading = false;
  String? _errorMessage;

  List<EmployeeModel> get employees => List.unmodifiable(_employees);
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  String get searchQuery => _searchQuery;
  String get departmentFilter => _departmentFilter;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalEmployeesCount => _employees.length;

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

  Future<void> fetchEmployees({String? officeId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _employees = await api.listEmployees(officeId: officeId, size: 100);
      _activities = await api.listActivities(scope: 'OFFICE', officeId: officeId);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EmployeeModel?> addEmployee(EmployeeModel employee) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await api.createEmployee(employee);
      _employees = [created, ..._employees];
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EmployeeModel?> updateEmployee(EmployeeModel updated) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final saved = await api.updateEmployee(updated);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteEmployee(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await api.deleteEmployee(id);
      _employees = _employees.where((e) => e.id != id).toList();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EmployeeModel?> uploadEmployeePhoto(
      String id, Uint8List bytes, String filename) async {
    try {
      final saved = await api.uploadEmployeePhoto(id, bytes, filename);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<EmployeeModel?> deleteEmployeePhoto(String id) async {
    try {
      final saved = await api.deleteEmployeePhoto(id);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<EmployeeModel?> uploadEmployeeDocument(
      String id, Uint8List bytes, String filename) async {
    try {
      final saved = await api.uploadEmployeeDocument(id, bytes, filename);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<EmployeeModel?> deleteEmployeeDocument(String id) async {
    try {
      final saved = await api.deleteEmployeeDocument(id);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }
}
