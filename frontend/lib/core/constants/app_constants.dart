/// Application-wide constants and demo credentials for the OMS frontend.
class AppConstants {
  AppConstants._();

  static const String appTitle = 'Office Management System';
  static const String appShortName = 'OMS';
  static const String appTagline =
      'Unified Workspace, Office & Workforce Administration';

  // Backend REST API base URL (override with --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  // Demo 12-digit organization activation codes
  static const String demoOfficeCode = '102488901234';
  static const List<String> validDemoOfficeCodes = [
    '102488901234',
    '482910374651',
    '990123456789',
  ];

  // Demo Super Admin credentials
  static const String demoSuperAdminUsername = 'superadmin';
  static const String demoSuperAdminPassword = 'Admin@123';

  // Demo Normal User credentials
  static const String demoNormalUsername = 'user@oms.com';
  static const String demoNormalPassword = 'User@123';

  // Responsive breakpoints
  static const double mobileBreakpoint = 650;
  static const double desktopBreakpoint = 960;

  // SharedPreferences keys
  static const String prefDarkSidebar = 'oms_compact_mode';
  static const String prefEmailNotifications = 'oms_email_notifications';
  static const String prefAutoBackup = 'oms_auto_backup';
  static const String prefShiftReminders = 'oms_shift_reminders';
  static const String prefLastOfficeId = 'oms_last_office_id';
  static const String prefAuthToken = 'oms_auth_token';
  static const String prefAuthRole = 'oms_auth_role';
  static const String prefUserJson = 'oms_user_json';
  static const String prefOfflinePunches = 'oms_offline_punches';
}
