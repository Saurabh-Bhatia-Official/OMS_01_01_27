import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/alerts_channels_view.dart';
import 'package:oms_frontend/screens/enterprise/api_calendar_view.dart';
import 'package:oms_frontend/screens/enterprise/backup_sla_view.dart';
import 'package:oms_frontend/screens/enterprise/doc_versioning_esign_view.dart';
import 'package:oms_frontend/screens/enterprise/geo_biometric_view.dart';
import 'package:oms_frontend/screens/enterprise/security_sso_view.dart';
import 'package:oms_frontend/screens/enterprise/subscription_billing_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  http.Response ok(dynamic data, {int status = 200}) {
    return http.Response(
      jsonEncode({'success': true, 'message': 'OK', 'data': data}),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  ApiClient createMockClient(List<String> requestedPaths) {
    final mock = MockClient((request) async {
      final path = request.url.path;
      requestedPaths.add('${request.method} $path');

      if (path == '/api/geofence') {
        return ok([
          {
            'id': 'gf-1',
            'name': 'HQ Main Gate',
            'latitude': 12.9716,
            'longitude': 77.5946,
            'radiusMeters': 150,
            'enforced': true,
          }
        ]);
      }
      if (path == '/api/biometric/devices') {
        return ok([
          {
            'id': 'bio-1',
            'deviceName': 'Lobby Scanner',
            'vendor': 'ZKTeco',
            'serialNumber': 'ZK-9901',
            'status': 'PENDING_EXTERNAL_CONFIG',
          }
        ]);
      }
      if (path == '/api/biometric/logs') {
        return ok({'items': []});
      }
      if (path == '/api/geofence/attendance-report') {
        return ok({
          'totalRecords': 12,
          'geofenceCheckIns': 10,
          'lateArrivals': 1,
          'earlyDepartures': 0,
          'outsideGeofenceCount': 1,
          'biometricDevices': 1,
        });
      }
      if (path == '/api/media') {
        return ok({
          'items': [
            {
              'id': 'doc-1',
              'fileName': 'Policy.pdf',
              'fileType': 'application/pdf',
              'folder': 'oms/enterprise/docs',
              'uploadedBy': 'admin',
            }
          ]
        });
      }
      if (path == '/api/signatures') {
        return ok([
          {
            'id': 'sig-1',
            'media_file_id': 'doc-1',
            'signer_name': 'Ravi Kumar',
            'signer_email': 'ravi@oms.com',
            'provider': 'INTERNAL',
            'status': 'PENDING',
          }
        ]);
      }
      if (path == '/api/alerts/rules') {
        return ok([
          {
            'id': 'ar-1',
            'name': 'Late Alert',
            'event_type': 'LATE_ATTENDANCE',
            'channel': 'IN_APP',
            'recipient_role': 'Manager',
            'enabled': true,
          }
        ]);
      }
      if (path == '/api/alerts/templates') {
        return ok([
          {
            'id': 'at-1',
            'name': 'Late Template',
            'event_type': 'LATE_ATTENDANCE',
            'channel': 'EMAIL',
            'subject_template': 'Late Check-In',
            'body_template': 'Employee checked in late.',
          }
        ]);
      }
      if (path == '/api/alerts/logs') {
        return ok([]);
      }
      if (path == '/api/alerts/providers') {
        return ok([
          {'channel': 'IN_APP', 'configured': true, 'status': 'ACTIVE'},
          {'channel': 'EMAIL', 'configured': false, 'status': 'PENDING_EXTERNAL_CONFIG'},
        ]);
      }
      if (path == '/api/integrations/api-keys') {
        return ok([
          {
            'id': 'ak-1',
            'name': 'BI Export Key',
            'key_prefix': 'oms_live_ab',
            'scopes': 'READ',
            'rate_limit_per_min': 60,
            'usage_count': 42,
            'is_active': true,
          }
        ]);
      }
      if (path == '/api/integrations/api-keys/usage') {
        return ok({'activeKeys': 1, 'totalRequests': 42, 'rateLimitedCount': 0});
      }
      if (path == '/api/integrations/calendars') {
        return ok([]);
      }
      if (path == '/api/integrations/calendars/providers') {
        return ok([
          {'provider': 'GOOGLE', 'configured': false, 'status': 'PENDING_EXTERNAL_CONFIG'},
          {'provider': 'OUTLOOK', 'configured': false, 'status': 'PENDING_EXTERNAL_CONFIG'},
        ]);
      }
      if (path == '/api/security/overview') {
        return ok({'ssoProviderCount': 0, 'activeSessions': 1, 'failedLogins': 0});
      }
      if (path == '/api/security/policy') {
        return ok({'min_password_length': 10, 'max_login_attempts': 5, 'mfa_required': true});
      }
      if (path == '/api/security/sso') {
        return ok([]);
      }
      if (path == '/api/security/sessions') {
        return ok([
          {
            'id': 'ses-1',
            'user_id': 'usr-1',
            'device_info': 'Chrome Windows',
            'ip_address': '127.0.0.1',
            'status': 'ACTIVE',
          }
        ]);
      }
      if (path == '/api/security/login-attempts') {
        return ok([]);
      }
      if (path == '/api/audit/logs') {
        return ok({'items': []});
      }
      if (path == '/api/backups') {
        return ok([
          {
            'id': 'bkp-1',
            'backupName': 'OMS-MANUAL-1',
            'backupType': 'MANUAL',
            'recordCount': 10,
            'sizeBytes': 512,
            'retentionDays': 30,
          }
        ]);
      }
      if (path == '/api/backups/health-report') {
        return ok({'uptimePercent': 99.9, 'totalChecks': 100, 'successfulChecks': 100});
      }
      if (path == '/api/backups/sla-config') {
        return ok({'target_uptime_percent': 99.5, 'storage_provider': 'POSTGRES_SNAPSHOT', 'retention_days': 30});
      }
      if (path == '/api/backups/uptime/downtime') {
        return ok([]);
      }
      if (path == '/api/billing/plans') {
        return ok([
          {
            'id': 'pln-1',
            'plan_code': 'PRO_50',
            'name': 'Pro 50',
            'currency': 'INR',
            'monthly_price': 4999,
            'annual_price': 49990,
            'max_seats': 50,
            'modules_included': '01-50',
          }
        ]);
      }
      if (path == '/api/billing/subscriptions') {
        return ok([
          {
            'id': 'sub-1',
            'organization_name': 'OMS Enterprise',
            'plan_name': 'Pro 50',
            'billing_cycle': 'MONTHLY',
            'seats_used': 12,
            'seats_purchased': 50,
            'renewal_date': '2027-01-23',
            'status': 'ACTIVE',
          }
        ]);
      }
      if (path == '/api/billing/invoices') {
        return ok([
          {
            'id': 'inv-1',
            'invoice_number': 'INV-1001',
            'currency': 'INR',
            'amount': 4999,
            'organization_name': 'OMS Enterprise',
            'billing_period': '2026-12',
            'status': 'PENDING',
          }
        ]);
      }
      if (path == '/api/billing/seat-usage') {
        return ok({
          'planName': 'Pro 50',
          'activeSeats': 12,
          'inactiveSeats': 38,
          'maxSeats': 50,
          'seatUtilizationPercent': 24,
          'activeOffices': 2,
        });
      }

      return ok({});
    });

    return ApiClient(baseUrl: 'http://localhost:8080', httpClient: mock);
  }

  Widget wrap(Widget child, ApiClient client) {
    return ChangeNotifierProvider(
      create: (_) => EnterpriseProvider(client),
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Future<void> setSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('Module 1: GeoBiometricView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const GeoBiometricView(isAdmin: true, officeId: 'off-1'), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.textContaining('HQ Main Gate'), findsOneWidget);
    expect(find.textContaining('Lobby Scanner'), findsOneWidget);
    expect(paths, contains('GET /api/geofence'));
    expect(paths, contains('GET /api/biometric/devices'));
  });

  testWidgets('Module 2: DocVersioningEsignView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const DocVersioningEsignView(officeId: 'off-1'), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.text('Policy.pdf'), findsOneWidget);
    expect(find.textContaining('Ravi Kumar'), findsOneWidget);
    expect(paths, contains('GET /api/media'));
    expect(paths, contains('GET /api/signatures'));
  });

  testWidgets('Module 3: AlertsChannelsView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const AlertsChannelsView(), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Late Alert'), findsOneWidget);
    expect(paths, contains('GET /api/alerts/rules'));
    expect(paths, contains('GET /api/alerts/templates'));
  });

  testWidgets('Module 4: ApiCalendarView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const ApiCalendarView(officeId: 'off-1'), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.textContaining('BI Export Key'), findsOneWidget);
    expect(paths, contains('GET /api/integrations/api-keys'));
    expect(paths, contains('GET /api/integrations/calendars/providers'));
  });

  testWidgets('Module 5: SecuritySsoView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const SecuritySsoView(), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.text('10 chars'), findsOneWidget);
    expect(paths, contains('GET /api/security/overview'));
    expect(paths, contains('GET /api/security/policy'));
  });

  testWidgets('Module 6: BackupSlaView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const BackupSlaView(), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.textContaining('OMS-MANUAL-1'), findsOneWidget);
    expect(find.text('99.9%'), findsOneWidget);
    expect(paths, contains('GET /api/backups'));
    expect(paths, contains('GET /api/backups/health-report'));
  });

  testWidgets('Module 7: SubscriptionBillingView loads and renders API data', (tester) async {
    await setSize(tester);
    final paths = <String>[];
    await tester.pumpWidget(wrap(const SubscriptionBillingView(), createMockClient(paths)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pro 50'), findsWidgets);
    expect(find.textContaining('INV-1001'), findsOneWidget);
    expect(paths, contains('GET /api/billing/plans'));
    expect(paths, contains('GET /api/billing/invoices'));
  });
}
