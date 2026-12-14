import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/routes/app_routes.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/core/theme/app_theme.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:provider/provider.dart';

/// Root OMS application widget configuring API services, providers, theme, and navigation.
class OmsApp extends StatelessWidget {
  final OmsApiService? apiService;

  const OmsApp({super.key, this.apiService});

  @override
  Widget build(BuildContext context) {
    final resolvedApi = apiService ?? OmsApiService(ApiClient());

    return MultiProvider(
      providers: [
        Provider<OmsApiService>.value(value: resolvedApi),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(resolvedApi)..loadPreferences(),
        ),
        ChangeNotifierProvider(create: (_) => OfficeProvider(resolvedApi)),
        ChangeNotifierProvider(create: (_) => UserProvider(resolvedApi)),
        ChangeNotifierProvider(create: (_) => EmployeeProvider(resolvedApi)),
        ChangeNotifierProvider(create: (_) => OfficeOpsProvider(resolvedApi)),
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
