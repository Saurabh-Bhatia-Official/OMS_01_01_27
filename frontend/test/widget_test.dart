import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:oms_frontend/app.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ApiClient buildMockApiClient() {
    final offices = <Map<String, dynamic>>[
      for (int i = 1; i <= 12; i++)
        {
          'id': 'off-$i',
          'name': i == 1
              ? 'Headquarters (India)'
              : (i == 2
                  ? 'Mumbai Branch Office'
                  : (i == 3 ? 'Client Regional Office' : 'Branch Office $i')),
          'code': i == 1
              ? '102488901234'
              : (i == 2
                  ? '482910374651'
                  : (i == 3
                      ? '990123456789'
                      : '${100000000000 + i * 1111111}')),
          'location': i == 1 ? 'Bengaluru, Karnataka' : 'India',
          'managerName': 'Aarav Sharma',
          'email': 'office$i@oms-enterprise.in',
          'phone': '+91 80 4421 8900',
          'userCount': 10,
          'employeeCount': 50,
          'status': 'Active',
          'type': i == 1 ? 'Headquarters' : 'Branch',
          'createdAt': DateTime.now().toIso8601String(),
        }
    ];

    final users = <Map<String, dynamic>>[
      for (int i = 1; i <= 10; i++)
        {
          'id': 'usr-$i',
          'fullName': i == 1 ? 'Aarav Sharma' : 'User $i',
          'username': i == 1 ? 'superadmin' : 'user$i',
          'email': i == 1 ? 'aarav@oms.com' : 'user$i@oms.com',
          'role': i == 1 ? 'Super Admin' : 'Staff',
          'officeId': 'off-1',
          'officeName': 'Headquarters (India)',
          'status': 'Active',
          'emailNotifications': true,
          'autoBackup': true,
          'shiftReminders': true,
          'compactMode': false,
          'lastLogin': DateTime.now().toIso8601String(),
        }
    ];

    final activities = <Map<String, dynamic>>[
      {
        'id': 'act-1',
        'title': 'System initialized',
        'subtitle': 'Neon PostgreSQL connected',
        'actor': 'System',
        'category': 'system',
        'createdAt': DateTime.now().toIso8601String(),
      }
    ];

    http.Response ok(dynamic data, {int status = 200}) {
      return http.Response(
        jsonEncode({'success': true, 'message': 'OK', 'data': data}),
        status,
        headers: {'content-type': 'application/json'},
      );
    }

    http.Response err(String message, {int status = 400}) {
      return http.Response(
        jsonEncode({'success': false, 'message': message}),
        status,
        headers: {'content-type': 'application/json'},
      );
    }

    final mockClient = MockClient((request) async {
      final path = request.url.path;
      final method = request.method;

      if (path == '/api/auth/verify-office-code' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final code = body['code']?.toString() ?? '';
        final found = offices.where((o) => o['code'] == code).firstOrNull;
        if (found == null) {
          return err('No registered office found for code $code', status: 404);
        }
        return ok({'verified': true, 'office': found});
      }

      if (path == '/api/auth/create-office-account' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': 'off-new',
          'name': body['name'],
          'code': '555666777888',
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

      if (path == '/api/auth/register-super-admin' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          'id': 'usr-new',
          'fullName': body['fullName'],
          'username': body['username'],
          'email': body['email'],
          'role': 'Super Admin',
          'officeId': body['officeId'] ?? 'off-1',
          'officeName': body['officeName'] ?? 'Headquarters (India)',
          'status': 'Active',
          'emailNotifications': true,
          'autoBackup': true,
          'shiftReminders': true,
          'compactMode': false,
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

      if (path == '/api/auth/login' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final isSuper = body['loginType'] == 'SUPER_ADMIN';
        final user = {
          'id': isSuper ? 'usr-1' : 'usr-4',
          'fullName': isSuper ? 'Aarav Sharma' : 'Sneha Kapoor',
          'username': body['username'],
          'email': isSuper ? 'aarav@oms.com' : 'user@oms.com',
          'role': isSuper ? 'Super Admin' : 'Staff',
          'officeId': 'off-1',
          'officeName': 'Headquarters (India)',
          'status': 'Active',
          'emailNotifications': true,
          'autoBackup': true,
          'shiftReminders': true,
          'compactMode': false,
          'lastLogin': DateTime.now().toIso8601String(),
        };
        return ok({
          'token': 'mock-jwt-token',
          'tokenType': 'Bearer',
          'expiresInMs': 86400000,
          'user': user,
        });
      }

      if (path == '/api/dashboard/super-admin' && method == 'GET') {
        return ok({
          'totalOffices': offices.length,
          'activeOffices': offices.length,
          'totalUsers': users.length,
          'totalEmployees': 10,
          'totalRecords': offices.length + users.length + 10,
          'systemUptime': '99.2%',
          'topOffices': offices.take(3).toList(),
          'recentActivities': activities,
        });
      }

      if (path == '/api/offices' && method == 'GET') {
        return ok({
          'items': offices,
          'page': 0,
          'size': 100,
          'totalElements': offices.length,
          'totalPages': 1,
          'last': true,
        });
      }

      if (path == '/api/offices/selectable' && method == 'GET') {
        return ok(offices.where((o) => o['status'] == 'Active').toList());
      }

      if (path.startsWith('/api/offices/') && method == 'DELETE') {
        final id = path.split('/').last;
        offices.removeWhere((o) => o['id'] == id);
        return ok(null);
      }

      if (path == '/api/users' && method == 'GET') {
        return ok({
          'items': users,
          'page': 0,
          'size': 100,
          'totalElements': users.length,
          'totalPages': 1,
          'last': true,
        });
      }

      if (path == '/api/employees' && method == 'GET') {
        return ok({
          'items': [],
          'page': 0,
          'size': 100,
          'totalElements': 0,
          'totalPages': 1,
          'last': true,
        });
      }

      if (path == '/api/activities' && method == 'GET') {
        return ok({
          'items': activities,
          'page': 0,
          'size': 20,
          'totalElements': activities.length,
          'totalPages': 1,
          'last': true,
        });
      }

      if (path == '/api/reports/summary' && method == 'GET') {
        return ok({
          'period': 'This Month',
          'superAdmin': true,
          'breakdown': [
            {
              'label': 'Active Offices',
              'progress': 1.0,
              'countLabel': '${offices.length} / ${offices.length} active'
            }
          ],
          'availableReports': [
            {
              'title': 'Multi-Office Operations Summary',
              'description': 'Consolidated activity across branches',
              'category': 'Operations',
            }
          ],
        });
      }

      if (path == '/api/reports/punctuality' && method == 'GET') {
        return ok({
          'period': 'This Month',
          'totalPunches': 20,
          'onTimeCount': 18,
          'lateCount': 2,
          'halfDayCount': 0,
          'punctualityRate': 90.0,
        });
      }

      if (path == '/api/reports/leave-utilization' && method == 'GET') {
        return ok({
          'period': 'This Month',
          'totalRequests': 2,
          'totalApprovedDays': 3,
          'byType': [
            {
              'leaveType': 'Casual Leave',
              'requestsCount': 2,
              'approvedDays': 3,
              'pendingDays': 0,
            }
          ],
        });
      }

      if (path == '/api/notifications' && method == 'GET') {
        return ok({
          'unreadCount': 1,
          'items': [
            {
              'id': 'ntf-1',
              'title': 'Workspace Ready',
              'message': 'All modules synced.',
              'category': 'SYSTEM',
              'read': false,
              'createdAt': DateTime.now().toIso8601String(),
            }
          ],
        });
      }

      if (path == '/api/workspace/settings' && method == 'GET') {
        return ok({
          'id': 'cfg-1',
          'organizationName': 'OMS Enterprise',
          'workingDays': 'MON,TUE,WED,THU,FRI',
          'weekendDays': 'SAT,SUN',
          'defaultShiftStart': '09:00',
          'defaultShiftEnd': '17:30',
          'gracePeriodMinutes': 15,
          'halfDayThresholdMinutes': 120,
          'defaultCasualLeaves': 10,
          'defaultSickLeaves': 6,
          'timezone': 'Asia/Kolkata',
          'backupRetentionDays': 30,
          'autoDailyBackup': true,
        });
      }

      if (path == '/api/rbac/permissions' && method == 'GET') {
        return ok([
          {
            'id': 'perm-1',
            'roleName': 'Manager',
            'moduleName': 'EMPLOYEES',
            'canView': true,
            'canCreate': true,
            'canEdit': true,
            'canApprove': false,
            'canDelete': false,
            'branchScoped': true,
            'custom': false,
          }
        ]);
      }

      if (path == '/api/backups' && method == 'GET') {
        return ok([
          {
            'id': 'bkp-1',
            'backupName': 'OMS-SCHEDULED-1',
            'backupType': 'SCHEDULED',
            'recordCount': 25,
            'sizeBytes': 1024,
            'checksum': 'abc',
            'status': 'COMPLETED',
            'retentionDays': 30,
            'createdAt': DateTime.now().toIso8601String(),
          }
        ]);
      }

      if (path == '/api/office-ops/dashboard' && method == 'GET') {
        return ok({
          'officeId': 'off-1',
          'officeName': 'Headquarters (India)',
          'todayAttendance': null,
          'attendancePercentage': 92,
          'leaveBalance': {
            'casualUsed': 2,
            'casualTotal': 10,
            'sickUsed': 1,
            'sickTotal': 6,
          },
          'pendingTasks': [
            {
              'id': 'tsk-1',
              'officeId': 'off-1',
              'officeName': 'Headquarters (India)',
              'title': 'Submit weekly report',
              'priority': 'High',
              'status': 'Pending',
              'dueDate': '2026-12-17',
              'createdAt': DateTime.now().toIso8601String(),
            }
          ],
          'upcomingMeetings': [
            {
              'id': 'mtg-1',
              'officeId': 'off-1',
              'title': 'Team Stand-up Meeting',
              'timeSlot': '10:30 AM – 11:00 AM',
              'locationOrDetail': 'Conference Room A',
              'meetingDate': '2026-12-17',
              'highlighted': true,
            }
          ],
          'recentNotices': [
            {
              'id': 'ntc-1',
              'title': 'Holiday Notice',
              'detail': 'Office holiday notice',
              'publishedAt': DateTime.now().toIso8601String(),
            }
          ],
        });
      }

      if (path == '/api/office-ops/tasks' && method == 'GET') {
        return ok({
          'items': [
            {
              'id': 'tsk-1',
              'officeId': 'off-1',
              'title': 'Submit weekly report',
              'priority': 'High',
              'status': 'Pending',
              'dueDate': '2026-12-17',
              'createdAt': DateTime.now().toIso8601String(),
            }
          ],
          'page': 0,
          'size': 50,
          'totalElements': 1,
          'totalPages': 1,
          'last': true,
        });
      }

      return ok({});
    });

    return ApiClient(baseUrl: 'http://localhost:8080', httpClient: mockClient);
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
    await tester.pumpWidget(OmsApp(apiClient: buildMockApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('Office Management System'), findsOneWidget);
    expect(find.text('Enter 12-Digit Code'), findsOneWidget);

    await tester.tap(find.text('Enter Code'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '12345');
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Code must be exactly 12 numeric digits'), findsOneWidget);

    await tester.tap(find.text('Use Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Login Type'), findsOneWidget);
    expect(find.text('Super Admin Login'), findsOneWidget);
    expect(find.text('Normal Login'), findsOneWidget);
  });

  testWidgets(
      'Office registration -> Create Super Admin -> Super Admin Dashboard & CRUD via API',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(OmsApp(apiClient: buildMockApiClient()));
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
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();

    expect(find.text('Choose Login Type'), findsOneWidget);
    await tester.tap(find.text('Super Admin Login'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fill Demo'));
    await tester.pump();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Total Offices'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Total Users'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('Recent Activity'), findsOneWidget);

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

    await tester.tap(sidebarItem('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Workspace Preferences'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(sidebarItem('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(ElevatedButton, 'Logout'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Choose Login Type'), findsOneWidget);
  });

  testWidgets(
      'Normal Login -> Office Selection -> Office Dashboard via API',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(OmsApp(apiClient: buildMockApiClient()));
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
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Headquarters (India)'), findsOneWidget);
    expect(find.text('Mumbai Branch Office'), findsOneWidget);
    expect(find.text('Client Regional Office'), findsOneWidget);

    await tester.ensureVisible(find.text('Headquarters (India)'));
    await tester.tap(find.text('Headquarters (India)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to Headquarters (India)'));
    await tester.tap(find.text('Continue to Headquarters (India)'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Sneha!'), findsOneWidget);
    expect(find.text("Today's Attendance"), findsOneWidget);
    expect(find.text('92%'), findsOneWidget);
    expect(find.textContaining('Submit weekly report'), findsOneWidget);

    await tester.tap(sidebarItem('My Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Tasks (1)'), findsOneWidget);

    await setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);
  });
}
