import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:oms_frontend/app.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/core/services/oms_api_service.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  OmsApiService createMockApiService() {
    final offices = <Map<String, dynamic>>[
      {
        'id': 'off-1',
        'name': 'Headquarters (India)',
        'code': '102488901234',
        'location': 'Bengaluru, Karnataka',
        'managerName': 'Aarav Sharma',
        'email': 'hq@oms-enterprise.in',
        'phone': '+91 80 4421 8900',
        'userCount': 68,
        'employeeCount': 3250,
        'status': 'Active',
        'type': 'Headquarters',
        'createdAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'off-2',
        'name': 'Mumbai Branch Office',
        'code': '482910374651',
        'location': 'Mumbai, Maharashtra',
        'managerName': 'Priya Nair',
        'email': 'mumbai@oms-enterprise.in',
        'phone': '+91 22 6120 4500',
        'userCount': 36,
        'employeeCount': 940,
        'status': 'Active',
        'type': 'Branch',
        'createdAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'off-3',
        'name': 'Client Regional Office',
        'code': '990123456789',
        'location': 'Hyderabad, Telangana',
        'managerName': 'Rohan Mehta',
        'email': 'regional@oms-enterprise.in',
        'phone': '+91 40 3012 7788',
        'userCount': 28,
        'employeeCount': 615,
        'status': 'Active',
        'type': 'Regional',
        'createdAt': DateTime.now().toIso8601String(),
      },
    ];

    final users = <Map<String, dynamic>>[
      {
        'id': 'usr-1',
        'fullName': 'Aarav Sharma',
        'username': 'superadmin',
        'email': 'aarav.sharma@oms-enterprise.in',
        'role': 'Super Admin',
        'officeId': 'off-1',
        'officeName': 'Headquarters (India)',
        'status': 'Active',
        'lastLogin': DateTime.now().toIso8601String(),
      },
    ];

    final employees = <Map<String, dynamic>>[
      {
        'id': 'emp-1',
        'employeeCode': 'EMP-1001',
        'fullName': 'Arjun Deshmukh',
        'designation': 'Senior Operations Lead',
        'department': 'Operations',
        'email': 'arjun.d@oms-enterprise.in',
        'phone': '+91 98201 11223',
        'shift': 'Morning (09:00 - 17:30)',
        'status': 'Active',
        'officeId': 'off-1',
        'officeName': 'Headquarters (India)',
      },
    ];

    http.Response ok(dynamic data, {int status = 200}) => http.Response(
          jsonEncode({'success': true, 'message': 'OK', 'data': data}),
          status,
          headers: {'content-type': 'application/json'},
        );

    final mockClient = MockClient((request) async {
      final path = request.url.path;
      final method = request.method;

      if (path.endsWith('/auth/verify-office-code') && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['code'] == '102488901234') {
          return ok({'verified': true, 'office': offices.first});
        }
        return http.Response(
          jsonEncode({'success': false, 'message': 'Office code not found'}),
          404,
        );
      }

      if (path.endsWith('/auth/create-office-account') && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': 'off-new',
          'name': body['name'],
          'code': '777888999000',
          'location': body['location'],
          'managerName': body['managerName'],
          'email': body['email'],
          'phone': body['phone'],
          'userCount': 1,
          'employeeCount': 1,
          'status': 'Active',
          'type': body['type'] ?? 'Branch',
          'createdAt': DateTime.now().toIso8601String(),
        };
        offices.insert(0, created);
        return ok(created, status: 201);
      }

      if (path.endsWith('/auth/register-super-admin') && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': 'usr-new',
          'fullName': body['fullName'],
          'username': body['username'],
          'email': body['email'],
          'role': 'Super Admin',
          'officeId': 'off-new',
          'officeName': body['officeName'] ?? 'Headquarters (India)',
          'status': 'Active',
          'lastLogin': DateTime.now().toIso8601String(),
        };
        users.insert(0, created);
        return ok({
          'token': 'mock-jwt-token',
          'tokenType': 'Bearer',
          'expiresInMs': 86400000,
          'user': created,
        }, status: 201);
      }

      if (path.endsWith('/auth/login') && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final isSuper = body['loginType'] == 'SUPER_ADMIN';
        return ok({
          'token': 'mock-jwt-token',
          'tokenType': 'Bearer',
          'expiresInMs': 86400000,
          'user': isSuper
              ? users.first
              : {
                  'id': 'usr-4',
                  'fullName': 'Vaishu Employee',
                  'username': 'user@oms.com',
                  'email': 'user@oms.com',
                  'role': 'Staff',
                  'officeId': 'off-1',
                  'officeName': 'Headquarters (India)',
                  'status': 'Active',
                  'lastLogin': DateTime.now().toIso8601String(),
                },
        });
      }

      if (path.endsWith('/dashboard/super-admin')) {
        return ok({
          'totalOffices': offices.length,
          'activeOffices': offices.length,
          'totalUsers': users.length,
          'totalEmployees': employees.length,
          'totalRecords': offices.length + users.length + employees.length,
          'systemUptime': '99.2%',
          'topOffices': offices.take(3).toList(),
          'recentActivities': [],
        });
      }

      if (path.endsWith('/offices/selectable')) {
        return ok(offices);
      }

      if (path.endsWith('/offices') && method == 'GET') {
        return ok({'items': offices, 'page': 0, 'size': 50, 'totalElements': offices.length, 'totalPages': 1, 'last': true});
      }

      if (path.contains('/offices/') && method == 'DELETE') {
        final id = path.split('/').last;
        offices.removeWhere((o) => o['id'] == id);
        return ok(null);
      }

      if (path.endsWith('/users') && method == 'GET') {
        return ok({'items': users, 'page': 0, 'size': 50, 'totalElements': users.length, 'totalPages': 1, 'last': true});
      }

      if (path.endsWith('/employees') && method == 'GET') {
        return ok({'items': employees, 'page': 0, 'size': 50, 'totalElements': employees.length, 'totalPages': 1, 'last': true});
      }

      if (path.endsWith('/activities')) {
        return ok({'items': [], 'page': 0, 'size': 20, 'totalElements': 0, 'totalPages': 0, 'last': true});
      }

      if (path.endsWith('/reports/summary')) {
        return ok({
          'period': 'This Month',
          'superAdmin': true,
          'breakdown': [
            {'label': 'Active Offices', 'progress': 1.0, 'countLabel': '${offices.length} / ${offices.length} active'},
          ],
          'availableReports': [
            {'title': 'Multi-Office Operations Summary', 'description': 'Live summary', 'category': 'Operations'},
          ],
        });
      }

      if (path.endsWith('/office-ops/dashboard')) {
        return ok({
          'officeId': 'off-1',
          'officeName': 'Headquarters (India)',
          'todayAttendance': null,
          'attendancePercentage': 92,
          'leaveBalance': {'casualUsed': 4, 'casualTotal': 10, 'sickUsed': 2, 'sickTotal': 6},
          'pendingTasks': [
            {'id': 'tsk-1', 'officeId': 'off-1', 'title': 'Submit weekly report', 'priority': 'High', 'status': 'Pending'},
          ],
          'upcomingMeetings': [
            {'id': 'mtg-1', 'officeId': 'off-1', 'title': 'Team Stand-up Meeting', 'timeSlot': '10:30 AM – 11:00 AM', 'locationOrDetail': 'Conference Room A', 'meetingDate': '2026-12-11', 'highlighted': true},
          ],
          'recentNotices': [
            {'id': 'ntc-1', 'title': 'Holiday Notice', 'detail': 'Office closed on regional holiday.', 'publishedAt': DateTime.now().toIso8601String()},
          ],
        });
      }

      if (path.endsWith('/office-ops/attendance') || path.endsWith('/office-ops/leaves')) {
        return ok({'items': [], 'page': 0, 'size': 20, 'totalElements': 0, 'totalPages': 0, 'last': true});
      }

      return ok({});
    });

    return OmsApiService(ApiClient(client: mockClient));
  }

  Future<void> setSurfaceSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Finder sidebarItem(String label) => find.descendant(
        of: find.byType(OmsSidebar),
        matching: find.text(label),
      );

  testWidgets('12-digit code verification and Choose Login Type flow',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(OmsApp(apiService: createMockApiService()));
    await tester.pumpAndSettle();

    expect(find.text('Office Management System'), findsOneWidget);
    await tester.tap(find.text('Enter Code'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '12345');
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Code must be exactly 12 numeric digits'), findsOneWidget);

    await tester.tap(find.text('Use Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Choose Login Type'), findsOneWidget);
  });

  testWidgets(
      'Office registration -> Create Super Admin -> Super Admin Dashboard & CRUD',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(OmsApp(apiService: createMockApiService()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Account').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Apex Global Office');
    await tester.enterText(fields.at(1), 'Pune, India');
    await tester.enterText(fields.at(2), 'Rajesh Kumar');
    await tester.enterText(fields.at(3), 'rajesh@apex.in');
    await tester.enterText(fields.at(4), '9876543210');

    await tester.tap(find.text('Create Office Account').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Office Account Created Successfully!'), findsOneWidget);
    await tester.tap(find.text('Create Super Admin Account'));
    await tester.pumpAndSettle();

    final adminFields = find.byType(TextFormField);
    await tester.enterText(adminFields.at(0), 'Rajesh Kumar');
    await tester.enterText(adminFields.at(1), 'rajesh.admin');
    await tester.enterText(adminFields.at(2), 'rajesh.admin@apex.in');
    await tester.enterText(adminFields.at(3), 'Secret@123');
    await tester.enterText(adminFields.at(4), 'Secret@123');

    await tester.ensureVisible(find.text('Save Super Admin & Continue'));
    await tester.tap(find.text('Save Super Admin & Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Choose Login Type'), findsOneWidget);
    await tester.tap(find.text('Super Admin Login'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fill Demo'));
    await tester.pump();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Total Offices'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('99.2%'), findsOneWidget);

    await tester.tap(sidebarItem('Offices'));
    await tester.pumpAndSettle();
    expect(find.text('Apex Global Office'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Delete office').first);
    await tester.tap(find.byTooltip('Delete office').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(ElevatedButton, 'Delete'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Apex Global Office'), findsNothing);

    await tester.tap(sidebarItem('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Organization Analytics & Reports'), findsOneWidget);
  });

  testWidgets('Normal Login -> Office Selection -> Office Dashboard',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(OmsApp(apiService: createMockApiService()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Already Registered? Go to Login'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Normal Login'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).at(0), AppConstants.demoNormalUsername);
    await tester.enterText(
        find.byType(TextFormField).at(1), AppConstants.demoNormalPassword);
    await tester.tap(find.text('Login & Choose Office'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Headquarters (India)'), findsOneWidget);
    await tester.ensureVisible(find.text('Headquarters (India)'));
    await tester.tap(find.text('Headquarters (India)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to Headquarters (India)'));
    await tester.tap(find.text('Continue to Headquarters (India)'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Vaishu!'), findsOneWidget);
    expect(find.text("Today's Attendance"), findsOneWidget);
    expect(find.text('92%'), findsOneWidget);
    expect(find.textContaining('Submit weekly report'), findsOneWidget);
  });
}
