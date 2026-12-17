import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/employee_model.dart';

/// Manages employees, office workforce records, and Cloudinary photo/document uploads.
class EmployeeProvider extends ChangeNotifier {
  final ApiClient _api;

  EmployeeProvider(this._api);

  List<EmployeeModel> _employees = [];
  List<ActivityModel> _activities = [];
  String _searchQuery = '';
  String _departmentFilter = 'All';
  String _statusFilter = 'All';
  int _totalElements = 0;
  bool _isLoading = false;
  String? _lastError;

  List<EmployeeModel> get employees => List.unmodifiable(_employees);
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  String get searchQuery => _searchQuery;
  String get departmentFilter => _departmentFilter;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  int get totalEmployeesCount =>
      _totalElements > _employees.length ? _totalElements : _employees.length;

  List<String> get departments {
    final set = <String>{'All'};
    for (final emp in _employees) {
      if (emp.department.isNotEmpty) {
        set.add(emp.department);
      }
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
      final matchesDept =
          _departmentFilter == 'All' || emp.department == _departmentFilter;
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

  Future<void> loadEmployees({String? officeId}) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final data = await _api.get('/api/employees', queryParams: {
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 100,
      });
      if (data is Map<String, dynamic>) {
        _employees = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(EmployeeModel.fromJson)
            .toList();
        _totalElements =
            (data['totalElements'] as num?)?.toInt() ?? _employees.length;
      }

      final actData = await _api.get('/api/activities', queryParams: {
        'scope': 'OFFICE',
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        'page': 0,
        'size': 20,
      });
      if (actData is Map<String, dynamic>) {
        _activities = (actData['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ActivityModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<EmployeeModel?> addEmployee(EmployeeModel employee) async {
    _lastError = null;
    try {
      final data =
          await _api.post('/api/employees', body: employee.toRequestJson())
              as Map<String, dynamic>;
      final created = EmployeeModel.fromJson(data);
      _employees = [created, ..._employees];
      _totalElements++;
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<EmployeeModel?> updateEmployee(EmployeeModel updated) async {
    _lastError = null;
    try {
      final data = await _api.put('/api/employees/${updated.id}',
          body: updated.toRequestJson()) as Map<String, dynamic>;
      final saved = EmployeeModel.fromJson(data);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteEmployee(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/employees/$id');
      _employees = _employees.where((e) => e.id != id).toList();
      if (_totalElements > 0) _totalElements--;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<EmployeeModel?> uploadEmployeePhoto(
      String id, List<int> bytes, String filename) async {
    _lastError = null;
    try {
      final data = await _api.multipart(
        'POST',
        '/api/employees/$id/photo',
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
      ) as Map<String, dynamic>;
      final saved = EmployeeModel.fromJson(data);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<EmployeeModel?> uploadEmployeeDocument(
      String id, List<int> bytes, String filename) async {
    _lastError = null;
    try {
      final data = await _api.multipart(
        'POST',
        '/api/employees/$id/document',
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
      ) as Map<String, dynamic>;
      final saved = EmployeeModel.fromJson(data);
      _employees =
          _employees.map((e) => e.id == saved.id ? saved : e).toList();
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }
}
