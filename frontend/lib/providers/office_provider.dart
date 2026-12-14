import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/models/office_ops_models.dart';

/// Manages office records, onboarding API calls, active selection, and Super Admin overview.
class OfficeProvider extends ChangeNotifier {
  final OmsApiService api;

  OfficeProvider(this.api);

  List<OfficeModel> _offices = [];
  List<OfficeModel> _selectableOffices = [];
  List<ActivityModel> _activities = [];
  SuperAdminDashboardModel? _dashboard;
  OfficeModel? _selectedOffice;
  String _searchQuery = '';
  String _statusFilter = 'All';
  bool _isLoading = false;
  String? _errorMessage;

  List<OfficeModel> get offices => List.unmodifiable(_offices);
  List<OfficeModel> get selectableOffices =>
      List.unmodifiable(_selectableOffices);
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  SuperAdminDashboardModel? get dashboard => _dashboard;
  OfficeModel? get selectedOffice => _selectedOffice;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalOfficesCount => _dashboard?.totalOffices ?? _offices.length;
  int get totalUsersMetric => _dashboard?.totalUsers ?? 0;
  int get totalRecordsMetric => _dashboard?.totalRecords ?? 0;
  String get systemUptimeLabel => _dashboard?.systemUptime ?? '99.2%';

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

  Future<void> loadSuperAdminDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final summary = await api.getSuperAdminDashboard();
      _dashboard = summary;
      _activities = summary.recentActivities;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchOffices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _offices = await api.listOffices(size: 100);
      if (_selectedOffice == null && _offices.isNotEmpty) {
        _selectedOffice = _offices.first;
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSelectableOffices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _selectableOffices = await api.listSelectableOffices();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchActivities() async {
    try {
      _activities = await api.listActivities(scope: 'SUPER_ADMIN');
      notifyListeners();
    } catch (_) {}
  }

  Future<OfficeModel?> verifyOfficeCode(String rawCode) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final verifiedOffice = await api.verifyOfficeCode(rawCode);
      _selectedOffice = verifiedOffice;
      return verifiedOffice;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await api.createOfficeAccount(
        name: name,
        location: location,
        managerName: managerName,
        email: email,
        phone: phone,
        type: type,
      );
      _offices = [created, ..._offices];
      _selectedOffice = created;
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OfficeModel?> addOffice(OfficeModel office) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await api.createOffice(office);
      _offices = [created, ..._offices];
      await _refreshDashboardQuietly();
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OfficeModel?> updateOffice(OfficeModel office) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await api.updateOffice(office);
      _offices = _offices.map((o) => o.id == updated.id ? updated : o).toList();
      if (_selectedOffice?.id == updated.id) {
        _selectedOffice = updated;
      }
      await _refreshDashboardQuietly();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteOffice(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await api.deleteOffice(id);
      _offices = _offices.where((o) => o.id != id).toList();
      if (_selectedOffice?.id == id) {
        _selectedOffice = _offices.firstOrNull;
      }
      await _refreshDashboardQuietly();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OfficeModel?> uploadOfficeLogo(
      String id, Uint8List bytes, String filename) async {
    try {
      final updated = await api.uploadOfficeLogo(id, bytes, filename);
      _offices = _offices.map((o) => o.id == updated.id ? updated : o).toList();
      if (_selectedOffice?.id == updated.id) {
        _selectedOffice = updated;
      }
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<OfficeModel?> deleteOfficeLogo(String id) async {
    try {
      final updated = await api.deleteOfficeLogo(id);
      _offices = _offices.map((o) => o.id == updated.id ? updated : o).toList();
      if (_selectedOffice?.id == updated.id) {
        _selectedOffice = updated;
      }
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<void> _refreshDashboardQuietly() async {
    try {
      _dashboard = await api.getSuperAdminDashboard();
      _activities = _dashboard!.recentActivities;
    } catch (_) {}
  }
}
