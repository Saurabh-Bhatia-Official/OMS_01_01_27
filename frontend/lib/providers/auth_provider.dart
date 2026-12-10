import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserSessionRole { none, superAdmin, normalUser }

/// Local frontend authentication, onboarding state, and demo preferences.
class AuthProvider extends ChangeNotifier {
  UserSessionRole _role = UserSessionRole.none;
  String _currentUserName = 'Guest';
  String _currentUserEmail = '';
  OfficeModel? _pendingCreatedOffice;
  String _verifiedOfficeCode = '';

  // Registered demo Super Admin credentials (seeded + updated when user creates one)
  final Map<String, String> _superAdminCredentials = {
    AppConstants.demoSuperAdminUsername: AppConstants.demoSuperAdminPassword,
    'admin@oms.com': AppConstants.demoSuperAdminPassword,
  };

  // Registered demo Normal User credentials
  final Map<String, String> _normalUserCredentials = {
    AppConstants.demoNormalUsername: AppConstants.demoNormalPassword,
    'user': AppConstants.demoNormalPassword,
    'employee@oms.com': AppConstants.demoNormalPassword,
  };

  // User preferences persisted locally via SharedPreferences
  bool _emailNotifications = true;
  bool _autoBackup = true;
  bool _shiftReminders = true;
  bool _compactMode = false;

  UserSessionRole get role => _role;
  String get currentUserName => _currentUserName;
  String get currentUserEmail => _currentUserEmail;
  OfficeModel? get pendingCreatedOffice => _pendingCreatedOffice;
  String get verifiedOfficeCode => _verifiedOfficeCode;

  bool get emailNotifications => _emailNotifications;
  bool get autoBackup => _autoBackup;
  bool get shiftReminders => _shiftReminders;
  bool get compactMode => _compactMode;

  bool get isAuthenticated => _role != UserSessionRole.none;

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _emailNotifications =
          prefs.getBool(AppConstants.prefEmailNotifications) ?? true;
      _autoBackup = prefs.getBool(AppConstants.prefAutoBackup) ?? true;
      _shiftReminders = prefs.getBool(AppConstants.prefShiftReminders) ?? true;
      _compactMode = prefs.getBool(AppConstants.prefDarkSidebar) ?? false;
      notifyListeners();
    } catch (_) {
      // Safe fallback in test or restricted environments
    }
  }

  Future<void> updatePreference({
    bool? emailNotifications,
    bool? autoBackup,
    bool? shiftReminders,
    bool? compactMode,
  }) async {
    if (emailNotifications != null) _emailNotifications = emailNotifications;
    if (autoBackup != null) _autoBackup = autoBackup;
    if (shiftReminders != null) _shiftReminders = shiftReminders;
    if (compactMode != null) _compactMode = compactMode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
          AppConstants.prefEmailNotifications, _emailNotifications);
      await prefs.setBool(AppConstants.prefAutoBackup, _autoBackup);
      await prefs.setBool(AppConstants.prefShiftReminders, _shiftReminders);
      await prefs.setBool(AppConstants.prefDarkSidebar, _compactMode);
    } catch (_) {
      // Safe fallback
    }
  }

  void setPendingCreatedOffice(OfficeModel office) {
    _pendingCreatedOffice = office;
    _verifiedOfficeCode = office.code;
    notifyListeners();
  }

  void setVerifiedOfficeCode(String code) {
    _verifiedOfficeCode = code;
    notifyListeners();
  }

  void registerSuperAdmin({
    required String fullName,
    required String username,
    required String email,
    required String password,
  }) {
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    _superAdminCredentials[normalizedUsername] = password;
    _superAdminCredentials[normalizedEmail] = password;
    _currentUserName = fullName.trim();
    _currentUserEmail = email.trim();
    notifyListeners();
  }

  bool loginSuperAdmin({
    required String username,
    required String password,
  }) {
    final key = username.trim().toLowerCase();
    final storedPassword = _superAdminCredentials[key];
    if (storedPassword != null && storedPassword == password) {
      _role = UserSessionRole.superAdmin;
      _currentUserName = key == AppConstants.demoSuperAdminUsername
          ? 'Aarav Sharma'
          : username.trim();
      _currentUserEmail =
          key.contains('@') ? key : 'aarav.sharma@oms-enterprise.in';
      notifyListeners();
      return true;
    }
    return false;
  }

  bool loginNormalUser({
    required String username,
    required String password,
  }) {
    final key = username.trim().toLowerCase();
    final storedPassword = _normalUserCredentials[key];
    if (storedPassword != null && storedPassword == password) {
      _role = UserSessionRole.normalUser;
      _currentUserName =
          (key == AppConstants.demoNormalUsername || key == 'user')
              ? 'Vaishu Employee'
              : username.trim();
      _currentUserEmail = key.contains('@') ? key : 'user@oms.com';
      notifyListeners();
      return true;
    }
    return false;
  }

  void logout() {
    _role = UserSessionRole.none;
    _currentUserName = 'Guest';
    _currentUserEmail = '';
    notifyListeners();
  }
}
