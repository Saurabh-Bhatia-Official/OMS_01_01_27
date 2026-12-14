/// Application-wide constants and API configuration for the OMS frontend.
class AppConstants {
  AppConstants._();

  static const String appTitle = 'Office Management System';
  static const String appShortName = 'OMS';
  static const String appTagline =
      'Unified Workspace, Office & Workforce Administration';

  // Backend REST API Base URL (override via --dart-define=OMS_API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'OMS_API_BASE_URL',
    defaultValue: 'http://localhost:8080/api',
  );

  // Reference hints shown in setup/login helpers
  static const String demoOfficeCode = '102488901234';
  static const String demoSuperAdminUsername = 'superadmin';
  static const String demoSuperAdminPassword = 'Admin@123';
  static const String demoNormalUsername = 'user@oms.com';
  static const String demoNormalPassword = 'User@123';

  // Responsive breakpoints
  static const double mobileBreakpoint = 650;
  static const double desktopBreakpoint = 960;

  // SharedPreferences keys
  static const String prefAuthToken = 'oms_jwt_token';
  static const String prefDarkSidebar = 'oms_compact_mode';
  static const String prefEmailNotifications = 'oms_email_notifications';
  static const String prefAutoBackup = 'oms_auto_backup';
  static const String prefShiftReminders = 'oms_shift_reminders';
  static const String prefLastOfficeId = 'oms_last_office_id';
}
