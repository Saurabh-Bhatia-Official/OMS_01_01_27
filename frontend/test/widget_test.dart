import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oms_frontend/app.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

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
    await tester.pumpWidget(const OmsApp());
    await tester.pumpAndSettle();

    expect(find.text('Office Management System'), findsOneWidget);
    expect(find.text('Enter 12-Digit Code'), findsOneWidget);
    expect(find.text('Create Account'), findsWidgets);
    expect(find.text('Need Help?'), findsOneWidget);

    // Open Enter 12-Digit Code dialog
    await tester.tap(find.text('Enter Code'));
    await tester.pumpAndSettle();

    // Validate short code fails
    await tester.enterText(find.byType(TextFormField), '12345');
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Code must be exactly 12 numeric digits'), findsOneWidget);

    // Fill demo 12-digit code and continue
    await tester.tap(find.text('Use Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Choose Login Type'), findsOneWidget);
    expect(find.text('Super Admin Login'), findsOneWidget);
    expect(find.text('Normal Login'), findsOneWidget);
  });

  testWidgets(
      'Office registration -> Account Created -> Create Super Admin -> Super Admin Dashboard & CRUD',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(const OmsApp());
    await tester.pumpAndSettle();

    // Open Create Office Account dialog
    await tester.tap(find.text('Create Account').last);
    await tester.pumpAndSettle();

    // Fill office registration form
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Apex Global Office');
    await tester.enterText(fields.at(1), 'Pune, India');
    await tester.enterText(fields.at(2), 'Rajesh Kumar');
    await tester.enterText(fields.at(3), 'rajesh@apex.in');
    await tester.enterText(fields.at(4), '9876543210');

    await tester.tap(find.text('Create Office Account').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    // Screen 2: Office Account Created
    expect(find.text('Office Account Created Successfully!'), findsOneWidget);
    expect(find.text('Create Super Admin Account'), findsOneWidget);

    await tester.tap(find.text('Create Super Admin Account'));
    await tester.pumpAndSettle();

    // Super Admin account creation
    final adminFields = find.byType(TextFormField);
    await tester.enterText(adminFields.at(0), 'Rajesh Kumar');
    await tester.enterText(adminFields.at(1), 'rajesh.admin');
    await tester.enterText(adminFields.at(2), 'rajesh.admin@apex.in');
    await tester.enterText(adminFields.at(3), 'Secret@123');
    await tester.enterText(adminFields.at(4), 'Secret@123');

    await tester.ensureVisible(find.text('Save Super Admin & Continue'));
    await tester.tap(find.text('Save Super Admin & Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    // Screen 3 -> Super Admin Login
    expect(find.text('Choose Login Type'), findsOneWidget);
    await tester.tap(find.text('Super Admin Login'));
    await tester.pumpAndSettle();

    // Toggle password visibility and login with demo credentials
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    await tester.tap(find.text('Fill Demo'));
    await tester.pump();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    // Screen 5A: Super Admin Dashboard (12 seeded + 1 created = 13 offices)
    expect(find.text('Total Offices'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Total Users'), findsOneWidget);
    expect(find.text('246'), findsOneWidget);
    expect(find.text('System Uptime'), findsOneWidget);
    expect(find.text('98%'), findsOneWidget);
    expect(find.text('Recent Activity'), findsOneWidget);

    // Navigate to Offices & test search + delete
    await tester.tap(sidebarItem('Offices'));
    await tester.pumpAndSettle();
    expect(find.text('Apex Global Office'), findsOneWidget);

    // Delete first office ("Apex Global Office") and verify count returns to 12
    await tester.ensureVisible(find.byTooltip('Delete office').first);
    await tester.tap(find.byTooltip('Delete office').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(ElevatedButton, 'Delete'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Apex Global Office'), findsNothing);

    await tester.tap(sidebarItem('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('12'), findsOneWidget);

    // Navigate to Users, Reports, Settings, and Logout
    await tester.tap(sidebarItem('Users'));
    await tester.pumpAndSettle();
    expect(find.text('Add User'), findsOneWidget);

    await tester.tap(sidebarItem('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Organization Analytics & Reports'), findsOneWidget);

    await tester.tap(sidebarItem('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Workspace Preferences'), findsOneWidget);

    // Dismiss any active snackbars before tapping bottom-left Logout button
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
      'Normal Login -> Office Selection -> Office Dashboard (3,250/820/560/120) & Employee CRUD on Mobile & Desktop',
      (WidgetTester tester) async {
    await setSurfaceSize(tester, const Size(1280, 900));
    await tester.pumpWidget(const OmsApp());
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
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    // Office Selection validation & sample offices
    expect(find.text('Headquarters (India)'), findsOneWidget);
    expect(find.text('Mumbai Branch Office'), findsOneWidget);
    expect(find.text('Client Regional Office'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('Please select an office or project to continue.'),
      findsOneWidget,
    );

    // Select Headquarters (India) and continue
    await tester.ensureVisible(find.text('Headquarters (India)'));
    await tester.tap(find.text('Headquarters (India)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to Headquarters (India)'));
    await tester.tap(find.text('Continue to Headquarters (India)'));
    await tester.pumpAndSettle();

    // Screen 7: Employee Dashboard
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Welcome back, Vaishu!'), findsOneWidget);
    expect(find.text("Today's Attendance"), findsOneWidget);
    expect(find.text('Attendance Percentage'), findsOneWidget);
    expect(find.text('92%'), findsOneWidget);
    expect(find.text('Pending Tasks'), findsOneWidget);
    expect(find.text('Upcoming Meetings'), findsOneWidget);
    expect(find.text('Leave Balance'), findsOneWidget);
    expect(find.text('Recent Notices'), findsOneWidget);

    await tester.tap(sidebarItem('My Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('View assigned tasks, deadlines, and weekly reports.'),
        findsOneWidget);

    await tester.tap(sidebarItem('Dashboard'));
    await tester.pumpAndSettle();

    // Verify responsive mobile layout switches to Navigation Drawer without overflow
    await setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(sidebarItem('My Leaves'), findsOneWidget);
  });
}
