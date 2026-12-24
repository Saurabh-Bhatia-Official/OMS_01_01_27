import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/routes/app_routes.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/theme/app_theme.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:provider/provider.dart';

/// Root OMS application widget configuring API client, providers, theme, and navigation.
class OmsApp extends StatefulWidget {
  final ApiClient? apiClient;

  const OmsApp({super.key, this.apiClient});

  @override
  State<OmsApp> createState() => _OmsAppState();
}

class _OmsAppState extends State<OmsApp> {
  late final ApiClient _apiClient;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _apiClient),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(_apiClient)..loadPreferences(),
        ),
        ChangeNotifierProvider(create: (_) => OfficeProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => UserProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => EmployeeProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => OfficeOpsProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => EnterpriseProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => WorkforceHrProvider(_apiClient)),
        ChangeNotifierProvider(create: (_) => FinanceOpsProvider(_apiClient)),
        ChangeNotifierProvider(
            create: (_) => AnalyticsGovernanceProvider(_apiClient)),
      ],
      child: MaterialApp(
        title: AppConstants.appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.officeSetup,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
