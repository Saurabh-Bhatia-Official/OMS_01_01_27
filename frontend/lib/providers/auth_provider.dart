import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserSessionRole { none, superAdmin, normalUser }

/// Manages JWT authentication, onboarding state, current user profile, and preferences.
class AuthProvider extends ChangeNotifier {
  final OmsApiService api;

  AuthProvider(this.api);

  UserSessionRole _role = UserSessionRole.none;
  UserModel? _currentUser;
  OfficeModel? _pendingCreatedOffice;
  String _verifiedOfficeCode = '';
  bool _isLoading = false;
  String? _errorMessage;

  bool _emailNotifications = true;
  bool _autoBackup = true;
  bool _shiftReminders = true;
  bool _compactMode = false;

  UserSessionRole get role => _role;
  UserModel? get currentUser => _currentUser;
  String get currentUserName => _currentUser?.fullName ?? 'Guest';
  String get currentUserEmail => _currentUser?.email ?? '';
  String? get currentUserAvatarUrl => _currentUser?.avatarUrl;
  OfficeModel? get pendingCreatedOffice => _pendingCreatedOffice;
  String get verifiedOfficeCode => _verifiedOfficeCode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get emailNotifications => _emailNotifications;
  bool get autoBackup => _autoBackup;
  bool get shiftReminders => _shiftReminders;
  bool get compactMode => _compactMode;

  bool get isAuthenticated =>
      _role != UserSessionRole.none && api.client.hasToken;

  Future<void> loadPreferences() async {
    await api.client.loadToken();
    try {
      final prefs = await SharedPreferences.getInstance();
      _emailNotifications =
          prefs.getBool(AppConstants.prefEmailNotifications) ?? true;
      _autoBackup = prefs.getBool(AppConstants.prefAutoBackup) ?? true;
      _shiftReminders = prefs.getBool(AppConstants.prefShiftReminders) ?? true;
      _compactMode = prefs.getBool(AppConstants.prefDarkSidebar) ?? false;
    } catch (_) {
      // Safe fallback in restricted/test environments
    }

    if (api.client.hasToken) {
      try {
        final user = await api.getCurrentUser();
        _applyUserSession(user);
      } catch (_) {
        await api.client.setToken(null);
      }
    }
    notifyListeners();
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
    } catch (_) {}

    if (api.client.hasToken) {
      try {
        await api.updatePreferences(
          emailNotifications: emailNotifications,
          autoBackup: autoBackup,
          shiftReminders: shiftReminders,
          compactMode: compactMode,
        );
      } catch (_) {}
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

  Future<bool> registerSuperAdmin({
    required String fullName,
    required String username,
    required String email,
    required String password,
    String? officeId,
    String? officeName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await api.registerSuperAdmin(
        fullName: fullName,
        username: username,
        email: email,
        password: password,
        officeId: officeId ?? _pendingCreatedOffice?.id,
        officeName: officeName ?? _pendingCreatedOffice?.name,
      );
      _currentUser = res.user;
      _syncPrefsFromUser(res.user);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginSuperAdmin({
    required String username,
    required String password,
  }) async {
    return _performLogin(
      username: username,
      password: password,
      loginType: 'SUPER_ADMIN',
      targetRole: UserSessionRole.superAdmin,
    );
  }

  Future<bool> loginNormalUser({
    required String username,
    required String password,
  }) async {
    return _performLogin(
      username: username,
      password: password,
      loginType: 'NORMAL',
      targetRole: UserSessionRole.normalUser,
    );
  }

  Future<bool> _performLogin({
    required String username,
    required String password,
    required String loginType,
    required UserSessionRole targetRole,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await api.login(
        username: username,
        password: password,
        loginType: loginType,
      );
      _currentUser = res.user;
      _role = targetRole;
      _syncPrefsFromUser(res.user);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> requestPasswordReset(String email) async {
    return api.forgotPassword(email);
  }

  Future<bool> uploadMyAvatar(Uint8List bytes, String filename) async {
    final user = _currentUser;
    if (user == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await api.uploadUserAvatar(user.id, bytes, filename);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteMyAvatar() async {
    final user = _currentUser;
    if (user == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await api.deleteUserAvatar(user.id);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _role = UserSessionRole.none;
    _currentUser = null;
    _errorMessage = null;
    await api.client.setToken(null);
    notifyListeners();
  }

  void _applyUserSession(UserModel user) {
    _currentUser = user;
    _role = user.role.toLowerCase() == 'super admin'
        ? UserSessionRole.superAdmin
        : UserSessionRole.normalUser;
    _syncPrefsFromUser(user);
  }

  void _syncPrefsFromUser(UserModel user) {
    _emailNotifications = user.emailNotifications;
    _autoBackup = user.autoBackup;
    _shiftReminders = user.shiftReminders;
    _compactMode = user.compactMode;
  }
}
