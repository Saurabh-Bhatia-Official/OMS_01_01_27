import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/data/mock_data.dart';
import 'package:oms_frontend/models/activity_model.dart';
import 'package:oms_frontend/models/office_model.dart';

/// Manages office records, active office selection, and Super Admin overview state.
class OfficeProvider extends ChangeNotifier {
  List<OfficeModel> _offices = MockData.initialOffices();
  List<ActivityModel> _activities = MockData.initialSuperAdminActivities();
  OfficeModel? _selectedOffice;
  String _searchQuery = '';
  String _statusFilter = 'All';

  List<OfficeModel> get offices => List.unmodifiable(_offices);
  List<ActivityModel> get activities => List.unmodifiable(_activities);
  OfficeModel? get selectedOffice => _selectedOffice;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;

  /// Initial 12 offices; updates dynamically when offices are added or deleted.
  int get totalOfficesCount => _offices.length;

  /// Base 1208 records + offices + users (starts at 1,230 with 12 offices & 10 users).
  int totalRecordsCount(int userCount) => 1208 + _offices.length + userCount;

  String get systemUptimeLabel => '98%';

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

  bool verifyOfficeCode(String rawCode) {
    final clean = rawCode.replaceAll(RegExp(r'[\s\-]'), '');
    if (clean.length != 12) return false;
    final matchesKnown = _offices.any((o) => o.code == clean) ||
        AppConstants.validDemoOfficeCodes.contains(clean);
    if (matchesKnown) {
      final found = _offices.where((o) => o.code == clean).firstOrNull;
      if (found != null) {
        _selectedOffice = found;
      }
      logActivity(
        title: 'Office linked with 12-digit code',
        subtitle: 'Verified code ${clean.substring(0, 4)}-****-${clean.substring(8)}',
        actor: 'Onboarding Flow',
        category: ActivityCategory.office,
      );
      return true;
    }
    // Allow any valid 12-digit demo code for smooth frontend demonstration
    logActivity(
      title: 'Workspace verified with 12-digit code',
      subtitle: 'Demo organization code $clean accepted',
      actor: 'Onboarding Flow',
      category: ActivityCategory.office,
    );
    return true;
  }

  OfficeModel createOfficeFromSetup({
    required String name,
    required String location,
    required String managerName,
    required String email,
    required String phone,
    String type = 'Branch',
  }) {
    final generatedCode = _generate12DigitCode();
    final newOffice = OfficeModel(
      id: 'off-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      code: generatedCode,
      location: location.trim(),
      managerName: managerName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      userCount: 1,
      employeeCount: 1,
      status: 'Active',
      type: type,
      createdAt: DateTime.now(),
    );
    _offices = [newOffice, ..._offices];
    _selectedOffice = newOffice;
    logActivity(
      title: 'New office account created',
      subtitle: '${newOffice.name} (${newOffice.location})',
      actor: managerName.trim(),
      category: ActivityCategory.office,
    );
    notifyListeners();
    return newOffice;
  }

  void addOffice(OfficeModel office) {
    _offices = [office, ..._offices];
    logActivity(
      title: 'Office added',
      subtitle: '${office.name} • ${office.location}',
      actor: 'Super Admin',
      category: ActivityCategory.office,
    );
    notifyListeners();
  }

  void updateOffice(OfficeModel updated) {
    _offices = _offices.map((o) => o.id == updated.id ? updated : o).toList();
    if (_selectedOffice?.id == updated.id) {
      _selectedOffice = updated;
    }
    logActivity(
      title: 'Office details updated',
      subtitle: '${updated.name} (${updated.status})',
      actor: 'Super Admin',
      category: ActivityCategory.office,
    );
    notifyListeners();
  }

  void deleteOffice(String id) {
    final removed = _offices.where((o) => o.id == id).firstOrNull;
    _offices = _offices.where((o) => o.id != id).toList();
    if (_selectedOffice?.id == id) {
      _selectedOffice = _offices.firstOrNull;
    }
    if (removed != null) {
      logActivity(
        title: 'Office removed',
        subtitle: '${removed.name} was deleted from the directory',
        actor: 'Super Admin',
        category: ActivityCategory.office,
      );
    }
    notifyListeners();
  }

  void logActivity({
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

  void resetMockData() {
    _offices = MockData.initialOffices();
    _activities = MockData.initialSuperAdminActivities();
    _selectedOffice = null;
    clearFilters();
    notifyListeners();
  }

  String _generate12DigitCode() {
    final rng = Random();
    final buffer = StringBuffer();
    buffer.write(rng.nextInt(9) + 1); // non-zero leading digit
    for (int i = 1; i < 12; i++) {
      buffer.write(rng.nextInt(10));
    }
    return buffer.toString();
  }
}
