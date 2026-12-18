import 'package:flutter/foundation.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserSessionRole { none, superAdmin, normalUser }

/// Backend-integrated authentication, session persistence, and user preferences.
class AuthProvider extends ChangeNotifier {
  final ApiClient _api;

  AuthProvider(this._api);

  UserSessionRole _role = UserSessionRole.none;
  UserModel? _currentUser;
  String _currentUserName = 'Guest';
  String _currentUserEmail = '';
  OfficeModel? _pendingCreatedOffice;
  String _verifiedOfficeCode = '';
  String? _lastError;
  bool _isLoading = false;

  bool _emailNotifications = true;
  bool _autoBackup = true;
  bool _shiftReminders = true;
  bool _compactMode = false;

  UserSessionRole get role => _role;
  UserModel? get currentUser => _currentUser;
  String get currentUserName => _currentUserName;
  String get currentUserEmail => _currentUserEmail;
  OfficeModel? get pendingCreatedOffice => _pendingCreatedOffice;
  String get verifiedOfficeCode => _verifiedOfficeCode;
  String? get lastError => _lastError;
  bool get isLoading => _isLoading;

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

      final savedToken = prefs.getString(AppConstants.prefAuthToken);
      if (savedToken != null && savedToken.isNotEmpty) {
        _api.setToken(savedToken);
      }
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

    if (_api.hasToken) {
      try {
        await _api.patch('/api/auth/preferences', body: {
          'emailNotifications': _emailNotifications,
          'autoBackup': _autoBackup,
          'shiftReminders': _shiftReminders,
          'compactMode': _compactMode,
        });
      } catch (_) {
        // Keep local preference if server sync fails
      }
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
    _lastError = null;
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _api.post('/api/auth/register-super-admin', body: {
        'fullName': fullName.trim(),
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        if (officeId != null && officeId.isNotEmpty) 'officeId': officeId,
        if (officeName != null && officeName.isNotEmpty)
          'officeName': officeName,
      }) as Map<String, dynamic>;

      await _applyAuthResponse(data, isSuperAdminPortal: false);
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      return false;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginSuperAdmin({
    required String username,
    required String password,
    String? otpCode,
  }) async {
    return _login(
      username: username,
      password: password,
      loginType: 'SUPER_ADMIN',
      otpCode: otpCode,
      targetRole: UserSessionRole.superAdmin,
    );
  }

  Future<bool> loginNormalUser({
    required String username,
    required String password,
    String? otpCode,
  }) async {
    return _login(
      username: username,
      password: password,
      loginType: 'NORMAL',
      otpCode: otpCode,
      targetRole: UserSessionRole.normalUser,
    );
  }

  Future<bool> _login({
    required String username,
    required String password,
    required String loginType,
    required UserSessionRole targetRole,
    String? otpCode,
  }) async {
    _lastError = null;
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _api.post('/api/auth/login', body: {
        'username': username.trim(),
        'password': password,
        'loginType': loginType,
        if (otpCode != null && otpCode.isNotEmpty) 'otpCode': otpCode,
      }) as Map<String, dynamic>;

      await _applyAuthResponse(
        data,
        isSuperAdminPortal: true,
        forcedRole: targetRole,
      );
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      return false;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> requestPasswordReset(String email) async {
    try {
      final res = await _api.post('/api/auth/forgot-password', body: {
        'email': email.trim(),
      });
      return res?.toString() ?? 'Password reset instructions queued.';
    } on ApiException catch (e) {
      _lastError = e.message;
      return null;
    }
  }

  Future<UserModel?> uploadMyAvatar(List<int> bytes, String filename) async {
    final uid = _currentUser?.id;
    if (uid == null || uid.isEmpty) return null;
    try {
      final data = await _api.multipart(
        'POST',
        '/api/users/$uid/avatar',
        fieldName: 'file',
        bytes: bytes,
        filename: filename,
      ) as Map<String, dynamic>;
      _currentUser = UserModel.fromJson(data);
      notifyListeners();
      return _currentUser;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? jobTitle,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    _lastError = null;
    try {
      final data = await _api.patch('/api/auth/profile', body: {
        'fullName': fullName.trim(),
        'phone': phone?.trim(),
        'jobTitle': jobTitle?.trim(),
        'emergencyContactName': emergencyContactName?.trim(),
        'emergencyContactPhone': emergencyContactPhone?.trim(),
      }) as Map<String, dynamic>;
      _currentUser = UserModel.fromJson(data);
      _currentUserName = _currentUser!.fullName;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _lastError = null;
    try {
      await _api.post('/api/auth/change-password', body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> _applyAuthResponse(
    Map<String, dynamic> data, {
    required bool isSuperAdminPortal,
    UserSessionRole? forcedRole,
  }) async {
    final token = data['token']?.toString();
    final userJson = data['user'] as Map<String, dynamic>?;
    if (userJson != null) {
      final user = UserModel.fromJson(userJson);
      _currentUser = user;
      _currentUserName = user.fullName;
      _currentUserEmail = user.email;
      _emailNotifications = user.emailNotifications;
      _autoBackup = user.autoBackup;
      _shiftReminders = user.shiftReminders;
      _compactMode = user.compactMode;
    }

    if (isSuperAdminPortal) {
      _api.setToken(token);
      _role = forcedRole ?? UserSessionRole.normalUser;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (token != null) {
          await prefs.setString(AppConstants.prefAuthToken, token);
        }
        await prefs.setString(AppConstants.prefAuthRole, _role.name);
      } catch (_) {}
    }
  }

  Future<void> refreshCurrentUser() async {
    try {
      final data = await _api.get('/api/auth/me');
      if (data is Map<String, dynamic>) {
        _currentUser = UserModel.fromJson(data);
        _currentUserName = _currentUser!.fullName;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<String?> setupTwoFactor() async {
    _lastError = null;
    try {
      final data = await _api.post('/api/auth/2fa/setup') as Map<String, dynamic>;
      return data['secret']?.toString();
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> enableTwoFactor(String otpCode) async {
    _lastError = null;
    try {
      await _api.post('/api/auth/2fa/enable', body: {'otpCode': otpCode});
      await refreshCurrentUser();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> disableTwoFactor() async {
    _lastError = null;
    try {
      await _api.post('/api/auth/2fa/disable');
      await refreshCurrentUser();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _role = UserSessionRole.none;
    _currentUser = null;
    _currentUserName = 'Guest';
    _currentUserEmail = '';
    _lastError = null;
    _api.setToken(null);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefAuthToken);
      await prefs.remove(AppConstants.prefAuthRole);
    } catch (_) {}
  }
}
