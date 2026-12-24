import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:oms_frontend/core/services/api_client.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/assets_inventory_view.dart';
import 'package:oms_frontend/screens/enterprise/audit_compliance_view.dart';
import 'package:oms_frontend/screens/enterprise/multi_company_governance_view.dart';
import 'package:oms_frontend/screens/enterprise/org_chart_view.dart';
import 'package:oms_frontend/screens/enterprise/payroll_view.dart';
import 'package:oms_frontend/screens/enterprise/projects_sprints_view.dart';
import 'package:oms_frontend/screens/enterprise/recruitment_ats_view.dart';
import 'package:oms_frontend/screens/enterprise/remote_work_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  http.Response ok(dynamic data) => http.Response(
        jsonEncode({'success': true, 'message': 'OK', 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );

  ApiClient mockApi() => ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((req) async {
          final p = req.url.path;
          if (p == '/api/remote-work/policies') {
            return ok([
              {
                'id': 'pol-1',
                'name': 'Hybrid Standard',
                'default_mode': 'HYBRID',
                'max_remote_days_per_week': 2,
                'core_office_days': 'TUE,WED',
                'requires_approval': true,
              }
            ]);
          }
          if (p == '/api/remote-work/requests') {
            return ok([
              {
                'id': 'rw-1',
                'username': 'ananya',
                'work_mode': 'REMOTE',
                'start_date': '2026-12-25',
                'end_date': '2026-12-26',
                'reason': 'Deep focus work',
                'status': 'Pending',
              }
            ]);
          }
          if (p == '/api/projects') {
            return ok([
              {
                'id': 'prj-1',
                'code': 'OMS-CORE',
                'name': 'OMS Enterprise',
                'progress_percent': 60,
              }
            ]);
          }
          if (p == '/api/projects/prj-1/sprints') {
            return ok([
              {'id': 'spr-1', 'name': 'Sprint 1', 'status': 'Active'}
            ]);
          }
          if (p == '/api/projects/prj-1/tasks') {
            return ok([
              {'id': 'pt-1', 'title': 'Setup Kanban', 'status': 'Todo', 'priority': 'High'}
            ]);
          }
          if (p == '/api/payroll/statutory-rules') {
            return ok([
              {
                'id': 'stat-1',
                'jurisdiction': 'IN-KA',
                'rule_name': 'Karnataka Standard',
                'pf_rate_percent': 12,
                'professional_tax_flat': 200,
                'tax_rate_percent': 10,
                'overtime_hourly_rate': 350,
              }
            ]);
          }
          if (p == '/api/payroll/structures') return ok([]);
          if (p == '/api/payroll/runs') return ok([]);
          if (p == '/api/payroll/payslips') return ok([]);
          if (p == '/api/employees') return ok({'items': []});
          if (p == '/api/assets') {
            return ok([
              {
                'id': 'ast-1',
                'asset_tag': 'IT-LAP-01',
                'name': 'MacBook Pro 14',
                'category': 'Laptop',
                'serial_number': 'MBP-991',
                'status': 'Available',
              }
            ]);
          }
          if (p == '/api/ats/jobs') {
            return ok([
              {'id': 'job-1', 'job_code': 'ENG-01', 'title': 'Flutter Engineer', 'department': 'Engineering', 'openings': 2, 'status': 'Open'}
            ]);
          }
          if (p == '/api/ats/candidates') return ok([]);
          if (p == '/api/ats/applications') return ok([]);
          if (p == '/api/ats/pipeline') return ok([]);
          if (p == '/api/org-chart') {
            return ok({
              'totalEmployees': 1,
              'hierarchy': [
                {
                  'id': 'emp-1',
                  'employeeCode': 'EMP-001',
                  'fullName': 'Vikram Mehta',
                  'designation': 'VP Engineering',
                  'department': 'Engineering',
                  'directReports': [],
                }
              ]
            });
          }
          if (p == '/api/audit/logs') {
            return ok({
              'items': [
                {
                  'id': 'aud-1',
                  'module': 'PAYROLL',
                  'action': 'UPSERT_STATUTORY_RULE',
                  'actor_username': 'superadmin',
                  'description': 'Configured IN-KA',
                  'severity': 'INFO',
                }
              ]
            });
          }
          if (p == '/api/audit/compliance-summary') {
            return ok({'total_logs': 1, 'critical_events': 0});
          }
          if (p == '/api/governance/groups') return ok([]);
          if (p == '/api/governance/companies') {
            return ok([
              {'id': 'cmp-1', 'code': 'OMS-IN', 'name': 'OMS India Pvt Ltd', 'country': 'India', 'currency': 'INR', 'status': 'ACTIVE'}
            ]);
          }
          if (p == '/api/governance/consolidated-report') {
            return ok({'total_companies': 1, 'total_offices': 2});
          }
          return ok([]);
        }),
      );

  Widget wrap(ApiClient api, Widget child) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => OfficeProvider(api)),
          ChangeNotifierProvider(create: (_) => EmployeeProvider(api)),
          ChangeNotifierProvider(create: (_) => WorkforceHrProvider(api)),
          ChangeNotifierProvider(create: (_) => FinanceOpsProvider(api)),
          ChangeNotifierProvider(
              create: (_) => AnalyticsGovernanceProvider(api)),
        ],
        child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))),
      );

  testWidgets('RemoteWorkView renders policies and requests', (t) async {
    await t.pumpWidget(wrap(mockApi(), const RemoteWorkView(isAdmin: true)));
    await t.pumpAndSettle();
    expect(find.textContaining('Hybrid Standard'), findsOneWidget);
    expect(find.textContaining('ananya'), findsOneWidget);
  });

  testWidgets('ProjectsSprintsView renders projects and Kanban board', (t) async {
    await t.pumpWidget(wrap(mockApi(), const ProjectsSprintsView(isAdmin: true)));
    await t.pumpAndSettle();
    expect(find.textContaining('OMS-CORE'), findsOneWidget);
    expect(find.textContaining('Setup Kanban'), findsOneWidget);
  });

  testWidgets('PayrollView renders configurable statutory rules', (t) async {
    await t.pumpWidget(wrap(mockApi(), const PayrollView(isAdmin: true)));
    await t.pumpAndSettle();
    expect(find.textContaining('IN-KA'), findsOneWidget);
    expect(find.textContaining('Karnataka Standard'), findsOneWidget);
  });

  testWidgets('AssetsInventoryView renders registered assets', (t) async {
    await t.pumpWidget(wrap(mockApi(), const AssetsInventoryView(isAdmin: true)));
    await t.pumpAndSettle();
    expect(find.textContaining('MacBook Pro 14'), findsOneWidget);
  });

  testWidgets('RecruitmentAtsView renders job postings', (t) async {
    await t.pumpWidget(wrap(mockApi(), const RecruitmentAtsView(isAdmin: true)));
    await t.pumpAndSettle();
    expect(find.textContaining('Flutter Engineer'), findsOneWidget);
  });

  testWidgets('OrgChartView renders hierarchy node', (t) async {
    await t.pumpWidget(wrap(mockApi(), const OrgChartView()));
    await t.pumpAndSettle();
    expect(find.textContaining('Vikram Mehta'), findsOneWidget);
  });

  testWidgets('AuditComplianceView renders audit logs', (t) async {
    await t.pumpWidget(wrap(mockApi(), const AuditComplianceView()));
    await t.pumpAndSettle();
    expect(find.textContaining('UPSERT_STATUTORY_RULE'), findsOneWidget);
  });

  testWidgets('MultiCompanyGovernanceView renders companies', (t) async {
    await t.pumpWidget(wrap(mockApi(), const MultiCompanyGovernanceView()));
    await t.pumpAndSettle();
    expect(find.textContaining('OMS India Pvt Ltd'), findsOneWidget);
  });
}
