import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/models/office_ops_models.dart';

/// Manages office records, active office selection, and Super Admin overview via backend APIs.
class OfficeProvider extends ChangeNotifier {
  final ApiClient _api;

  OfficeProvider(this._api);

  List<OfficeModel> _offices = [];
  List<OfficeModel> _selectableOffices = [];
  List<ActivityModel> _activities = [];
  OfficeModel? _selectedOffice;
  String _searchQuery = '';
  String _statusFilter = 'All';

  int _dashboardTotalOffices = 0;
  int _dashboardTotalUsers = 0;
  int _dashboardTotalEmployees = 0;
  int _dashboardTotalRecords = 0;
  String _systemUptimeLabel = '99.2%';
  bool _isLoading = false;
  String? _lastError;

  List<OfficeModel> get offices => List.unmodifiable(_offices);
  List<OfficeModel> get selectableOffices =>
      List.unmodifiable(_selectableOffices.isNotEmpty
          ? _selectableOffices
          : _offices.where((o) => o.status == 'Active').toList());
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  OfficeModel? get selectedOffice => _selectedOffice;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  int get totalOfficesCount =>
      _offices.isNotEmpty ? _offices.length : _dashboardTotalOffices;

  int get dashboardTotalUsers => _dashboardTotalUsers;
  int get dashboardTotalEmployees => _dashboardTotalEmployees;

  int totalRecordsCount(int userCount) => _dashboardTotalRecords > 0
      ? _dashboardTotalRecords
      : (_offices.length + userCount + _dashboardTotalEmployees);

  String get systemUptimeLabel => _systemUptimeLabel;

  List<OfficeModel> get filteredOffices {
    final q = _searchQuery.trim().toLowerCase();
    return _offices.where((office) {
      final matchesSearch = q.isEmpty ||
          office.name.toLowerCase().contains(q) ||
          office.location.toLowerCase().contains(q) ||
          office.code.toLowerCase().contains(q) ||
          office.managerName.toLowerCase().contains(q);
      final matchesStatus =
          _statusFilter == 'All' || office.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _statusFilter = 'All';
    notifyListeners();
  }

  void selectOffice(OfficeModel? office) {
    _selectedOffice = office;
    notifyListeners();
  }

  Future<void> loadDashboardAndOffices() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _api.get('/api/dashboard/super-admin'),
        _api.get('/api/offices', queryParams: {'page': 0, 'size': 100}),
      ]);

      if (results[0] is Map<String, dynamic>) {
        final summary =
            SuperAdminDashboardModel.fromJson(results[0] as Map<String, dynamic>);
        _dashboardTotalOffices = summary.totalOffices;
        _dashboardTotalUsers = summary.totalUsers;
        _dashboardTotalEmployees = summary.totalEmployees;
        _dashboardTotalRecords = summary.totalRecords;
        _systemUptimeLabel = summary.systemUptime;
        _activities = summary.recentActivities;
      }

      if (results[1] is Map<String, dynamic>) {
        final items = (results[1]['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(OfficeModel.fromJson)
            .toList();
        _offices = items;
        if (_selectedOffice != null) {
          _selectedOffice =
              items.where((o) => o.id == _selectedOffice!.id).firstOrNull ??
                  _selectedOffice;
        }
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOffices() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final data =
          await _api.get('/api/offices', queryParams: {'page': 0, 'size': 100});
      if (data is Map<String, dynamic>) {
        _offices = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(OfficeModel.fromJson)
            .toList();
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSelectableOffices() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final data = await _api.get('/api/offices/selectable');
      if (data is List) {
        _selectableOffices = data
            .whereType<Map<String, dynamic>>()
            .map(OfficeModel.fromJson)
            .toList();
        if (_offices.isEmpty) {
          _offices = List.of(_selectableOffices);
        }
      }
    } on ApiException catch (e) {
      _lastError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshActivities() async {
    try {
      final data = await _api.get('/api/activities', queryParams: {
        'scope': 'SUPER_ADMIN',
        'page': 0,
        'size': 20,
      });
      if (data is Map<String, dynamic>) {
        _activities = (data['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ActivityModel.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> verifyOfficeCode(String rawCode) async {
    final clean = rawCode.replaceAll(RegExp(r'[\s\-]'), '');
    if (clean.length != 12) {
      _lastError = 'Code must be exactly 12 numeric digits.';
      notifyListeners();
      return false;
    }
    _lastError = null;
    try {
      final data = await _api.post('/api/auth/verify-office-code', body: {
        'code': clean,
      }) as Map<String, dynamic>;
      if (data['office'] is Map<String, dynamic>) {
        final office = OfficeModel.fromJson(data['office'] as Map<String, dynamic>);
        _selectedOffice = office;
      }
      notifyListeners();
      return data['verified'] == true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<OfficeModel?> createOfficeFromSetup({
    required String name,
    required String location,
    required String managerName,
    required String email,
    required String phone,
    String type = 'Branch',
  }) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/auth/create-office-account', body: {
        'name': name.trim(),
        'location': location.trim(),
        'managerName': managerName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'type': type,
      }) as Map<String, dynamic>;
      final created = OfficeModel.fromJson(data);
      _offices = [created, ..._offices];
      _selectedOffice = created;
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<OfficeModel?> addOffice(OfficeModel office) async {
    _lastError = null;
    try {
      final data = await _api.post('/api/offices', body: office.toRequestJson())
          as Map<String, dynamic>;
      final created = OfficeModel.fromJson(data);
      _offices = [created, ..._offices];
      notifyListeners();
      await refreshActivities();
      return created;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<OfficeModel?> updateOffice(OfficeModel updated) async {
    _lastError = null;
    try {
      final data = await _api.put('/api/offices/${updated.id}',
          body: updated.toRequestJson()) as Map<String, dynamic>;
      final saved = OfficeModel.fromJson(data);
      _offices = _offices.map((o) => o.id == saved.id ? saved : o).toList();
      if (_selectedOffice?.id == saved.id) {
        _selectedOffice = saved;
      }
      notifyListeners();
      await refreshActivities();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteOffice(String id) async {
    _lastError = null;
    try {
      await _api.delete('/api/offices/$id');
      _offices = _offices.where((o) => o.id != id).toList();
      if (_selectedOffice?.id == id) {
        _selectedOffice = _offices.firstOrNull;
      }
      notifyListeners();
      await refreshActivities();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<OfficeModel?> uploadOfficeLogo(
      String id, List<int> bytes, String filename) async {
    _lastError = null;
    try {
      final data = await _api.multipart(
        'POST',
        '/api/offices/$id/logo',
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
      ) as Map<String, dynamic>;
      final saved = OfficeModel.fromJson(data);
      _offices = _offices.map((o) => o.id == saved.id ? saved : o).toList();
      if (_selectedOffice?.id == saved.id) {
        _selectedOffice = saved;
      }
      notifyListeners();
      return saved;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  void logLocalActivity({
    required String title,
    required String subtitle,
    required String actor,
    required ActivityCategory category,
  }) {
    final entry = ActivityModel(
      id: 'act-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      subtitle: subtitle,
      actor: actor,
      category: category,
      timestamp: DateTime.now(),
    );
    _activities = [entry, ..._activities];
    notifyListeners();
  }
}
