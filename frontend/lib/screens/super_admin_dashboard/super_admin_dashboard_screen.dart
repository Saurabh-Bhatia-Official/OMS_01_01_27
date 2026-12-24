import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/screens/employees/employees_screen.dart';
import 'package:oms_frontend/screens/enterprise/alerts_channels_view.dart';
import 'package:oms_frontend/screens/enterprise/api_calendar_view.dart';
import 'package:oms_frontend/screens/enterprise/approvals_workflow_view.dart';
import 'package:oms_frontend/screens/enterprise/assets_inventory_view.dart';
import 'package:oms_frontend/screens/enterprise/audit_compliance_view.dart';
import 'package:oms_frontend/screens/enterprise/backup_sla_view.dart';
import 'package:oms_frontend/screens/enterprise/bulk_import_view.dart';
import 'package:oms_frontend/screens/enterprise/capacity_forecasting_view.dart';
import 'package:oms_frontend/screens/enterprise/desks_booking_view.dart';
import 'package:oms_frontend/screens/enterprise/doc_versioning_esign_view.dart';
import 'package:oms_frontend/screens/enterprise/executive_kpis_view.dart';
import 'package:oms_frontend/screens/enterprise/expenses_view.dart';
import 'package:oms_frontend/screens/enterprise/facilities_vendors_view.dart';
import 'package:oms_frontend/screens/enterprise/geo_biometric_view.dart';
import 'package:oms_frontend/screens/enterprise/helpdesk_view.dart';
import 'package:oms_frontend/screens/enterprise/leave_policies_view.dart';
import 'package:oms_frontend/screens/enterprise/multi_company_governance_view.dart';
import 'package:oms_frontend/screens/enterprise/offline_sync_view.dart';
import 'package:oms_frontend/screens/enterprise/onboarding_offboarding_view.dart';
import 'package:oms_frontend/screens/enterprise/org_chart_view.dart';
import 'package:oms_frontend/screens/enterprise/payroll_view.dart';
import 'package:oms_frontend/screens/enterprise/performance_okrs_view.dart';
import 'package:oms_frontend/screens/enterprise/projects_sprints_view.dart';
import 'package:oms_frontend/screens/enterprise/recruitment_ats_view.dart';
import 'package:oms_frontend/screens/enterprise/remote_work_view.dart';
import 'package:oms_frontend/screens/enterprise/security_sso_view.dart';
import 'package:oms_frontend/screens/enterprise/subscription_billing_view.dart';
import 'package:oms_frontend/screens/enterprise/supplies_pantry_view.dart';
import 'package:oms_frontend/screens/enterprise/surveys_engagement_view.dart';
import 'package:oms_frontend/screens/enterprise/timesheets_view.dart';
import 'package:oms_frontend/screens/enterprise/training_compliance_view.dart';
import 'package:oms_frontend/screens/enterprise/travel_fleet_view.dart';
import 'package:oms_frontend/screens/enterprise/visitors_frontdesk_view.dart';
import 'package:oms_frontend/screens/enterprise/workforce_analytics_view.dart';
import 'package:oms_frontend/screens/office_ops/office_ops_views.dart';
import 'package:oms_frontend/screens/offices/offices_screen.dart';
import 'package:oms_frontend/screens/reports/reports_screen.dart';
import 'package:oms_frontend/screens/settings/settings_screen.dart';
import 'package:oms_frontend/screens/users/users_screen.dart';
import 'package:oms_frontend/widgets/activity_list.dart';
import 'package:oms_frontend/widgets/app_header.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/dashboard_card.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:provider/provider.dart';

/// Screen 5A: Super Admin Dashboard shell with permanent desktop sidebar / mobile drawer.
class SuperAdminDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const SuperAdminDashboardScreen({super.key, required this.onLogout});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OfficeProvider>().loadDashboardAndOffices();
      context.read<UserProvider>().loadUsers();
      context.read<OfficeOpsProvider>().loadNotifications();
    });
  }

  static const List<SidebarItem> _navItems = [
    SidebarItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
    ),
    SidebarItem(
      label: 'Offices',
      icon: Icons.apartment_outlined,
      selectedIcon: Icons.apartment_rounded,
    ),
    SidebarItem(
      label: 'Users',
      icon: Icons.people_outline_rounded,
      selectedIcon: Icons.people_rounded,
    ),
    SidebarItem(
      label: 'Reports',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
    ),
    SidebarItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
    SidebarItem(
      label: 'Employee Records',
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge_rounded,
    ),
    SidebarItem(
      label: 'Attendance',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    SidebarItem(
      label: 'Documents',
      icon: Icons.folder_copy_outlined,
      selectedIcon: Icons.folder_copy_rounded,
    ),
    SidebarItem(
      label: 'Notices',
      icon: Icons.campaign_outlined,
      selectedIcon: Icons.campaign_rounded,
    ),
    SidebarItem(
      label: 'Leave Management',
      icon: Icons.event_available_outlined,
      selectedIcon: Icons.event_available_rounded,
    ),
    SidebarItem(
      label: 'Tasks',
      icon: Icons.fact_check_outlined,
      selectedIcon: Icons.fact_check_rounded,
    ),
    SidebarItem(
      label: 'Meetings / Shifts',
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_note_rounded,
    ),
    SidebarItem(
      label: 'Geo & Biometric',
      icon: Icons.fmd_good_outlined,
      selectedIcon: Icons.fmd_good_rounded,
    ),
    SidebarItem(
      label: 'Doc Versions & E-Sign',
      icon: Icons.history_edu_outlined,
      selectedIcon: Icons.history_edu_rounded,
    ),
    SidebarItem(
      label: 'Multi-Channel Alerts',
      icon: Icons.notifications_active_outlined,
      selectedIcon: Icons.notifications_active_rounded,
    ),
    SidebarItem(
      label: 'API & Calendar',
      icon: Icons.integration_instructions_outlined,
      selectedIcon: Icons.integration_instructions_rounded,
    ),
    SidebarItem(
      label: 'Security & SSO',
      icon: Icons.shield_outlined,
      selectedIcon: Icons.shield_rounded,
    ),
    SidebarItem(
      label: 'Backups & SLA',
      icon: Icons.backup_outlined,
      selectedIcon: Icons.backup_rounded,
    ),
    SidebarItem(
      label: 'Subscription & Billing',
      icon: Icons.payments_outlined,
      selectedIcon: Icons.payments_rounded,
    ),
    SidebarItem(
      label: 'Hybrid & Remote Work',
      icon: Icons.home_work_outlined,
      selectedIcon: Icons.home_work_rounded,
    ),
    SidebarItem(
      label: 'Leave Policies & Accruals',
      icon: Icons.policy_outlined,
      selectedIcon: Icons.policy_rounded,
    ),
    SidebarItem(
      label: 'Projects & Sprints',
      icon: Icons.view_kanban_outlined,
      selectedIcon: Icons.view_kanban_rounded,
    ),
    SidebarItem(
      label: 'Timesheets & Hours',
      icon: Icons.access_time_outlined,
      selectedIcon: Icons.access_time_filled_rounded,
    ),
    SidebarItem(
      label: 'Onboarding & Offboarding',
      icon: Icons.how_to_reg_outlined,
      selectedIcon: Icons.how_to_reg_rounded,
    ),
    SidebarItem(
      label: 'Performance & OKRs',
      icon: Icons.track_changes_outlined,
      selectedIcon: Icons.track_changes_rounded,
    ),
    SidebarItem(
      label: 'Training & Compliance',
      icon: Icons.school_outlined,
      selectedIcon: Icons.school_rounded,
    ),
    SidebarItem(
      label: 'Payroll & Statutory',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    SidebarItem(
      label: 'Expenses & Claims',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    SidebarItem(
      label: 'Assets & IT Inventory',
      icon: Icons.devices_other_outlined,
      selectedIcon: Icons.devices_other_rounded,
    ),
    SidebarItem(
      label: 'Helpdesk & Ticketing',
      icon: Icons.support_agent_outlined,
      selectedIcon: Icons.support_agent_rounded,
    ),
    SidebarItem(
      label: 'Visitors & Front-Desk',
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge_rounded,
    ),
    SidebarItem(
      label: 'Desks & Room Booking',
      icon: Icons.meeting_room_outlined,
      selectedIcon: Icons.meeting_room_rounded,
    ),
    SidebarItem(
      label: 'Stationery & Pantry',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
    ),
    SidebarItem(
      label: 'Facilities & Vendors',
      icon: Icons.build_outlined,
      selectedIcon: Icons.build_rounded,
    ),
    SidebarItem(
      label: 'Approval Workflows',
      icon: Icons.account_tree_outlined,
      selectedIcon: Icons.account_tree_rounded,
    ),
    SidebarItem(
      label: 'Pulse Surveys',
      icon: Icons.poll_outlined,
      selectedIcon: Icons.poll_rounded,
    ),
    SidebarItem(
      label: 'Recruitment (ATS)',
      icon: Icons.person_search_outlined,
      selectedIcon: Icons.person_search_rounded,
    ),
    SidebarItem(
      label: 'Org Chart',
      icon: Icons.hub_outlined,
      selectedIcon: Icons.hub_rounded,
    ),
    SidebarItem(
      label: 'Travel & Fleet',
      icon: Icons.flight_takeoff_outlined,
      selectedIcon: Icons.flight_takeoff_rounded,
    ),
    SidebarItem(
      label: 'Workforce Analytics',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
    ),
    SidebarItem(
      label: 'Executive KPIs',
      icon: Icons.speed_outlined,
      selectedIcon: Icons.speed_rounded,
    ),
    SidebarItem(
      label: 'Bulk Data Import',
      icon: Icons.upload_file_outlined,
      selectedIcon: Icons.upload_file_rounded,
    ),
    SidebarItem(
      label: 'Audit & Compliance',
      icon: Icons.verified_user_outlined,
      selectedIcon: Icons.verified_user_rounded,
    ),
    SidebarItem(
      label: 'Offline Check-In Sync',
      icon: Icons.sync_outlined,
      selectedIcon: Icons.sync_rounded,
    ),
    SidebarItem(
      label: 'Capacity Forecasting',
      icon: Icons.trending_up_outlined,
      selectedIcon: Icons.trending_up_rounded,
    ),
    SidebarItem(
      label: 'Multi-Company Governance',
      icon: Icons.corporate_fare_outlined,
      selectedIcon: Icons.corporate_fare_rounded,
    ),
  ];

  Future<void> _handleLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Logout',
      message:
          'Sign out of Super Admin Dashboard and return to login selection?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !mounted) return;

    context.read<AuthProvider>().logout();
    widget.onLogout();
  }

  void _selectSection(int index) {
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = Responsive.isDesktop(context);
    final auth = context.watch<AuthProvider>();

    final sidebar = OmsSidebar(
      items: _navItems,
      selectedIndex: _selectedIndex,
      onSelect: _selectSection,
      onLogout: _handleLogout,
      portalLabel: 'SUPER ADMIN PORTAL',
    );

    final titles = [
      ('Super Admin Dashboard', 'Organization overview & live system metrics'),
      (
        'Offices Management',
        'Add, edit, filter, and manage registered branches'
      ),
      (
        'Users Management',
        'Manage administrators, managers, and staff accounts'
      ),
      ('Reports & Analytics', 'System-wide operational metrics and exports'),
      ('Settings', 'Workspace configuration and local demo preferences'),
      ('Employee Records', 'Manage employees and workforce records'),
      ('Attendance Management', 'Monitor check-ins, absences, and attendance'),
      ('Document Management', 'Organize and manage office documents'),
      ('Notice & Announcement', 'Create and publish organization notices'),
      ('Leave Management', 'Review leave requests and balances'),
      ('Task Management', 'Assign and track organizational tasks'),
      ('Meetings / Shifts', 'Schedule meetings and manage shift rosters'),
      ('Geo-Fenced & Biometric Attendance', 'GPS geofence zones, check-in verification & biometric devices'),
      ('Document Versioning & E-Signatures', 'Revision history, Cloudinary versions & signature workflows'),
      ('Automated Multi-Channel Alerts', 'In-app, email, SMS & push rules, templates & delivery retries'),
      ('REST API & Calendar Integrations', 'API keys, rate limits, usage logs & calendar synchronization'),
      ('Enterprise Security & SSO Controls', 'Policies, OIDC/SAML2 providers, sessions & audit logs'),
      ('System Backup, Recovery & Uptime SLA', 'Snapshots, SHA-256 verify, confirmed restore & SLA reports'),
      ('Subscription, Licensing & Seat Billing', 'Plans, seat limits, renewals, cancellations & invoices'),
      ('Hybrid & Remote Work Management', 'Work mode policies, WFH requests & approvals'),
      ('Advanced Leave Policies & Accruals', 'Accrual rules, carry-forward & encashment'),
      ('Project & Sprint Workspace', 'Projects, sprint planning & Kanban board'),
      ('Timesheets & Work-Hour Logging', 'Daily/weekly time tracking & approvals'),
      ('Employee Onboarding & Offboarding', 'Joining checklists, asset return & exit clearance'),
      ('Performance Appraisals & OKRs', 'Review cycles, goals, KPIs & key results'),
      ('Training & Compliance Learning', 'Courses, enrollments, assessments & compliance'),
      ('Payroll & Statutory Rules', 'Jurisdiction rules, salary structures & payslips'),
      ('Employee Expense & Reimbursement', 'Claims, receipts, approvals & settlements'),
      ('Office Asset & IT Inventory', 'Asset registration, assignments & returns'),
      ('Internal Helpdesk & IT Ticketing', 'Support tickets, SLA tracking & comments'),
      ('Visitor & Front-Desk Management', 'Visitor check-in, badges & security registry'),
      ('Desk & Conference Room Booking', 'Hot desks, meeting rooms & conflict-free booking'),
      ('Office Stationery & Pantry Supplies', 'Stock inventory, requests & reorder levels'),
      ('Facility Maintenance & Vendors', 'Vendors, work orders & maintenance schedules'),
      ('Multi-Level Approval Workflows', 'Configurable sequential & parallel approvals'),
      ('Employee Engagement & Pulse Surveys', 'Surveys, polls & anonymous feedback analytics'),
      ('Recruitment & Applicant Tracking (ATS)', 'Job postings, candidates, pipeline & hiring'),
      ('Org Chart & Hierarchy Visualizer', 'Department structure & reporting hierarchy'),
      ('Travel & Fleet Desk Management', 'Business travel approvals & company vehicles'),
      ('Advanced Workforce Analytics', 'Attendance, productivity, leave & attrition trends'),
      ('Custom Executive KPI Dashboards', 'Configurable KPI widgets & executive snapshots'),
      ('Bulk Data Import & Migration', 'CSV employee imports, validation & job logs'),
      ('Audit Trail & Compliance Centre', 'Activity logs, security events & compliance'),
      ('Mobile App & Offline Check-In Sync', 'Offline punch queue & duplicate-safe sync'),
      ('Shift & Workforce Capacity Forecasting', 'Headcount demand & shift capacity planning'),
      ('Multi-Company & Group Governance', 'Holding groups, subsidiaries & tenant isolation'),
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: isDesktop ? null : Drawer(child: sidebar),
      body: Row(
        children: [
          if (isDesktop) sidebar,
          Expanded(
            child: Column(
              children: [
                AppHeader(
                  title: titles[_selectedIndex].$1,
                  subtitle: titles[_selectedIndex].$2,
                  userName: auth.currentUserName,
                  userRole: 'Super Admin',
                  showMenuButton: !isDesktop,
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onOpenSettings: () => _selectSection(4),
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildBody(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final activeOfficeId =
        context.watch<OfficeProvider>().selectedOffice?.id ?? 'off-1';
    switch (_selectedIndex) {
      case 0:
        return _SuperAdminOverview(
          onNavigateSection: _selectSection,
        );
      case 1:
        return const OfficesScreen();
      case 2:
        return const UsersScreen();
      case 3:
        return const ReportsScreen(isSuperAdmin: true);
      case 4:
        return const SettingsScreen(isSuperAdmin: true);
      case 5:
        return const EmployeesScreen();
      case 6:
        return const AttendanceModuleView(isAdmin: true);
      case 7:
        return const DocumentsModuleView();
      case 8:
        return const NoticesModuleView(isAdmin: true);
      case 9:
        return LeavesModuleView(isAdmin: true, officeId: activeOfficeId);
      case 10:
        return const TasksModuleView(isAdmin: true);
      case 11:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MeetingsModuleView(isAdmin: true),
            const SizedBox(height: 24),
            const ShiftsRosterModuleView(isAdmin: true),
          ],
        );
      case 12:
        return GeoBiometricView(isAdmin: true, officeId: activeOfficeId);
      case 13:
        return DocVersioningEsignView(officeId: activeOfficeId);
      case 14:
        return const AlertsChannelsView();
      case 15:
        return ApiCalendarView(officeId: activeOfficeId);
      case 16:
        return const SecuritySsoView();
      case 17:
        return const BackupSlaView();
      case 18:
        return const SubscriptionBillingView();
      case 19:
        return RemoteWorkView(isAdmin: true, officeId: activeOfficeId);
      case 20:
        return LeavePoliciesView(isAdmin: true, officeId: activeOfficeId);
      case 21:
        return ProjectsSprintsView(isAdmin: true, officeId: activeOfficeId);
      case 22:
        return TimesheetsView(isAdmin: true, officeId: activeOfficeId);
      case 23:
        return OnboardingOffboardingView(
            isAdmin: true, officeId: activeOfficeId);
      case 24:
        return PerformanceOkrsView(isAdmin: true, officeId: activeOfficeId);
      case 25:
        return TrainingComplianceView(isAdmin: true, officeId: activeOfficeId);
      case 26:
        return PayrollView(isAdmin: true, officeId: activeOfficeId);
      case 27:
        return ExpensesView(isAdmin: true, officeId: activeOfficeId);
      case 28:
        return AssetsInventoryView(isAdmin: true, officeId: activeOfficeId);
      case 29:
        return HelpdeskView(isAdmin: true, officeId: activeOfficeId);
      case 30:
        return VisitorsFrontdeskView(isAdmin: true, officeId: activeOfficeId);
      case 31:
        return DesksBookingView(isAdmin: true, officeId: activeOfficeId);
      case 32:
        return SuppliesPantryView(isAdmin: true, officeId: activeOfficeId);
      case 33:
        return FacilitiesVendorsView(isAdmin: true, officeId: activeOfficeId);
      case 34:
        return ApprovalsWorkflowView(isAdmin: true, officeId: activeOfficeId);
      case 35:
        return SurveysEngagementView(isAdmin: true, officeId: activeOfficeId);
      case 36:
        return RecruitmentAtsView(isAdmin: true, officeId: activeOfficeId);
      case 37:
        return OrgChartView(officeId: activeOfficeId);
      case 38:
        return TravelFleetView(isAdmin: true, officeId: activeOfficeId);
      case 39:
        return WorkforceAnalyticsView(officeId: activeOfficeId);
      case 40:
        return ExecutiveKpisView(officeId: activeOfficeId);
      case 41:
        return BulkImportView(officeId: activeOfficeId);
      case 42:
        return const AuditComplianceView();
      case 43:
        return OfflineSyncView(officeId: activeOfficeId);
      case 44:
        return CapacityForecastingView(officeId: activeOfficeId);
      case 45:
        return const MultiCompanyGovernanceView();
      default:
        return _SuperAdminOverview(
          onNavigateSection: _selectSection,
        );
    }
  }
}

class _SuperAdminOverview extends StatelessWidget {
  final ValueChanged<int> onNavigateSection;

  const _SuperAdminOverview({required this.onNavigateSection});

  @override
  Widget build(BuildContext context) {
    final officeProvider = context.watch<OfficeProvider>();
    final userProvider = context.watch<UserProvider>();
    final cols = Responsive.dashboardGridColumns(context);

    final cards = [
      DashboardCard(
        title: 'Total Offices',
        value: Formatters.numberWithCommas(officeProvider.totalOfficesCount),
        icon: Icons.apartment_rounded,
        accentColor: AppColors.primaryBlue,
        trendLabel: 'Active',
        onTap: () => onNavigateSection(1),
      ),
      DashboardCard(
        title: 'Total Users',
        value: Formatters.numberWithCommas(
          userProvider.totalUsersCount > 0
              ? userProvider.totalUsersCount
              : officeProvider.dashboardTotalUsers,
        ),
        icon: Icons.people_alt_rounded,
        accentColor: AppColors.darkBlue,
        trendLabel: '+4% mo',
        onTap: () => onNavigateSection(2),
      ),
      DashboardCard(
        title: 'Total Records',
        value: Formatters.numberWithCommas(
          officeProvider.totalRecordsCount(userProvider.users.length),
        ),
        icon: Icons.folder_copy_rounded,
        accentColor: const Color(0xFF2B78B5),
        trendLabel: 'Synced',
        onTap: () => onNavigateSection(3),
      ),
      DashboardCard(
        title: 'System Uptime',
        value: officeProvider.systemUptimeLabel,
        icon: Icons.verified_rounded,
        accentColor: AppColors.successGreen,
        trendLabel: 'Healthy',
        onTap: () => onNavigateSection(3),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 158,
          ),
          itemBuilder: (_, index) => cards[index],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 860;
            final activityPanel = ActivityList(
              title: 'Recent Activity',
              activities: officeProvider.activities,
            );
            final quickPanel = _QuickAdminActions(
              onOpenOffices: () => onNavigateSection(1),
              onOpenUsers: () => onNavigateSection(2),
              onOpenReports: () => onNavigateSection(3),
            );

            if (sideBySide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: activityPanel),
                  const SizedBox(width: 18),
                  Expanded(flex: 2, child: quickPanel),
                ],
              );
            }
            return Column(
              children: [
                activityPanel,
                const SizedBox(height: 18),
                quickPanel,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _QuickAdminActions extends StatelessWidget {
  final VoidCallback onOpenOffices;
  final VoidCallback onOpenUsers;
  final VoidCallback onOpenReports;

  const _QuickAdminActions({
    required this.onOpenOffices,
    required this.onOpenUsers,
    required this.onOpenReports,
  });

  @override
  Widget build(BuildContext context) {
    final offices = context.watch<OfficeProvider>().offices.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Management',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _actionTile(
            icon: Icons.add_business_rounded,
            title: 'Manage Offices',
            subtitle: 'Add, edit or remove branch offices',
            onTap: onOpenOffices,
          ),
          const SizedBox(height: 10),
          _actionTile(
            icon: Icons.manage_accounts_rounded,
            title: 'Manage Users',
            subtitle: 'Control roles and active accounts',
            onTap: onOpenUsers,
          ),
          const SizedBox(height: 10),
          _actionTile(
            icon: Icons.analytics_rounded,
            title: 'View System Reports',
            subtitle: 'Inspect usage & uptime summaries',
            onTap: onOpenReports,
          ),
          const Divider(height: 26),
          const Text(
            'Top Active Offices',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          ...offices.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.circle,
                        size: 8, color: AppColors.successGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        o.name,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${o.userCount} users',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.lightBlue,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primaryBlue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkBlue,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.primaryBlue),
            ],
          ),
        ),
      ),
    );
  }
}
