import 'package:flutter/material.dart';
import 'package:oms_frontend/screens/account_created/account_created_screen.dart';
import 'package:oms_frontend/screens/choose_login/choose_login_screen.dart';
import 'package:oms_frontend/screens/normal_login/normal_login_screen.dart';
import 'package:oms_frontend/screens/office_dashboard/office_dashboard_screen.dart';
import 'package:oms_frontend/screens/office_selection/office_selection_screen.dart';
import 'package:oms_frontend/screens/office_setup/office_setup_screen.dart';
import 'package:oms_frontend/screens/super_admin_dashboard/super_admin_dashboard_screen.dart';
import 'package:oms_frontend/screens/super_admin_login/create_super_admin_screen.dart';
import 'package:oms_frontend/screens/super_admin_login/super_admin_login_screen.dart';

/// Centralized Navigator route names and route generator for the 7-screen OMS flow.
class AppRoutes {
  AppRoutes._();

  static const String officeSetup = '/';
  static const String accountCreated = '/account-created';
  static const String createSuperAdmin = '/create-super-admin';
  static const String chooseLogin = '/choose-login';
  static const String superAdminLogin = '/super-admin-login';
  static const String superAdminDashboard = '/super-admin-dashboard';
  static const String normalLogin = '/normal-login';
  static const String officeSelection = '/office-selection';
  static const String officeDashboard = '/office-dashboard';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case officeSetup:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => OfficeSetupScreen(
            onCodeVerified: () =>
                Navigator.of(context).pushNamed(chooseLogin),
            onAccountCreated: () =>
                Navigator.of(context).pushNamed(accountCreated),
            onGoToLogin: () =>
                Navigator.of(context).pushNamed(chooseLogin),
          ),
        );

      case accountCreated:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => AccountCreatedScreen(
            onCreateSuperAdmin: () =>
                Navigator.of(context).pushNamed(createSuperAdmin),
            onSkipToLogin: () =>
                Navigator.of(context).pushNamed(chooseLogin),
          ),
        );

      case createSuperAdmin:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => CreateSuperAdminScreen(
            onAccountReady: () => Navigator.of(context).pushNamedAndRemoveUntil(
              chooseLogin,
              (route) => route.settings.name == officeSetup,
            ),
          ),
        );

      case chooseLogin:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => ChooseLoginScreen(
            onSelectSuperAdmin: () =>
                Navigator.of(context).pushNamed(superAdminLogin),
            onSelectNormalLogin: () =>
                Navigator.of(context).pushNamed(normalLogin),
            onBackToSetup: () => Navigator.of(context).pushNamedAndRemoveUntil(
              officeSetup,
              (_) => false,
            ),
          ),
        );

      case superAdminLogin:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => SuperAdminLoginScreen(
            onLoginSuccess: () => Navigator.of(context).pushNamedAndRemoveUntil(
              superAdminDashboard,
              (_) => false,
            ),
            onBack: () => Navigator.of(context).pop(),
          ),
        );

      case superAdminDashboard:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => SuperAdminDashboardScreen(
            onLogout: () => Navigator.of(context).pushNamedAndRemoveUntil(
              chooseLogin,
              (_) => false,
            ),
          ),
        );

      case normalLogin:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => NormalLoginScreen(
            onLoginSuccess: () =>
                Navigator.of(context).pushNamed(officeSelection),
            onBack: () => Navigator.of(context).pop(),
          ),
        );

      case officeSelection:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => OfficeSelectionScreen(
            onContinue: () => Navigator.of(context).pushNamedAndRemoveUntil(
              officeDashboard,
              (_) => false,
            ),
            onBack: () => Navigator.of(context).pop(),
          ),
        );

      case officeDashboard:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => OfficeDashboardScreen(
            onSwitchOffice: () =>
                Navigator.of(context).pushNamed(officeSelection),
            onLogout: () => Navigator.of(context).pushNamedAndRemoveUntil(
              chooseLogin,
              (_) => false,
            ),
          ),
        );

      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => OfficeSetupScreen(
            onCodeVerified: () =>
                Navigator.of(context).pushNamed(chooseLogin),
            onAccountCreated: () =>
                Navigator.of(context).pushNamed(accountCreated),
            onGoToLogin: () =>
                Navigator.of(context).pushNamed(chooseLogin),
          ),
        );
    }
  }
}
