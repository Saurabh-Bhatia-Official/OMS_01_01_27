import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/employees/employees_screen.dart';
import 'package:oms_frontend/screens/enterprise/approvals_workflow_view.dart';
import 'package:oms_frontend/screens/enterprise/desks_booking_view.dart';
import 'package:oms_frontend/screens/enterprise/doc_versioning_esign_view.dart';
import 'package:oms_frontend/screens/enterprise/expenses_view.dart';
import 'package:oms_frontend/screens/enterprise/facilities_vendors_view.dart';
import 'package:oms_frontend/screens/enterprise/geo_biometric_view.dart';
import 'package:oms_frontend/screens/enterprise/helpdesk_view.dart';
import 'package:oms_frontend/screens/enterprise/leave_policies_view.dart';
import 'package:oms_frontend/screens/enterprise/offline_sync_view.dart';
import 'package:oms_frontend/screens/enterprise/onboarding_offboarding_view.dart';
import 'package:oms_frontend/screens/enterprise/org_chart_view.dart';
import 'package:oms_frontend/screens/enterprise/payroll_view.dart';
import 'package:oms_frontend/screens/enterprise/performance_okrs_view.dart';
import 'package:oms_frontend/screens/enterprise/projects_sprints_view.dart';
import 'package:oms_frontend/screens/enterprise/remote_work_view.dart';
import 'package:oms_frontend/screens/enterprise/supplies_pantry_view.dart';
import 'package:oms_frontend/screens/enterprise/surveys_engagement_view.dart';
import 'package:oms_frontend/screens/enterprise/timesheets_view.dart';
import 'package:oms_frontend/screens/enterprise/training_compliance_view.dart';
import 'package:oms_frontend/screens/enterprise/travel_fleet_view.dart';
import 'package:oms_frontend/screens/office_ops/office_ops_views.dart';
import 'package:oms_frontend/screens/settings/settings_screen.dart';
import 'package:oms_frontend/widgets/app_header.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:provider/provider.dart';

/// Screen 7: Office Dashboard for Normal Users backed by Neon PostgreSQL & Cloudinary APIs.
class OfficeDashboardScreen extends StatefulWidget {
  final VoidCallback onSwitchOffice;
  final VoidCallback onLogout;

  const OfficeDashboardScreen({
    super.key,
    required this.onSwitchOffice,
    required this.onLogout,
  });

  @override
  State<OfficeDashboardScreen> createState() => _OfficeDashboardScreenState();
}

class _OfficeDashboardScreenState extends State<OfficeDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  static const List<SidebarItem> _navItems = [
    SidebarItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
    ),
    SidebarItem(
      label: 'My Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
    SidebarItem(
      label: 'Attendance',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    SidebarItem(
      label: 'My Leaves',
      icon: Icons.description_outlined,
      selectedIcon: Icons.description_rounded,
    ),
    SidebarItem(
      label: 'My Tasks',
      icon: Icons.task_alt_outlined,
      selectedIcon: Icons.task_alt_rounded,
    ),
    SidebarItem(
      label: 'Meetings',
      icon: Icons.desktop_windows_outlined,
      selectedIcon: Icons.desktop_windows_rounded,
    ),
    SidebarItem(
      label: 'Shifts',
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule_rounded,
    ),
    SidebarItem(
      label: 'Notices',
      icon: Icons.notifications_none_rounded,
      selectedIcon: Icons.notifications_rounded,
    ),
    SidebarItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
    SidebarItem(
      label: 'Remote & Hybrid Work',
      icon: Icons.home_work_outlined,
      selectedIcon: Icons.home_work_rounded,
    ),
    SidebarItem(
      label: 'Leave Policies',
      icon: Icons.policy_outlined,
      selectedIcon: Icons.policy_rounded,
    ),
    SidebarItem(
      label: 'Projects & Sprints',
      icon: Icons.view_kanban_outlined,
      selectedIcon: Icons.view_kanban_rounded,
    ),
    SidebarItem(
      label: 'Timesheets',
      icon: Icons.access_time_outlined,
      selectedIcon: Icons.access_time_filled_rounded,
    ),
    SidebarItem(
      label: 'Onboarding',
      icon: Icons.how_to_reg_outlined,
      selectedIcon: Icons.how_to_reg_rounded,
    ),
    SidebarItem(
      label: 'Performance & OKRs',
      icon: Icons.track_changes_outlined,
      selectedIcon: Icons.track_changes_rounded,
    ),
    SidebarItem(
      label: 'Training',
      icon: Icons.school_outlined,
      selectedIcon: Icons.school_rounded,
    ),
    SidebarItem(
      label: 'My Payslips',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    SidebarItem(
      label: 'My Expenses',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    SidebarItem(
      label: 'Helpdesk',
      icon: Icons.support_agent_outlined,
      selectedIcon: Icons.support_agent_rounded,
    ),
    SidebarItem(
      label: 'Desks & Rooms',
      icon: Icons.meeting_room_outlined,
      selectedIcon: Icons.meeting_room_rounded,
    ),
    SidebarItem(
      label: 'Supplies & Pantry',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
    ),
    SidebarItem(
      label: 'Facilities',
      icon: Icons.build_outlined,
      selectedIcon: Icons.build_rounded,
    ),
    SidebarItem(
      label: 'Docs & E-Sign',
      icon: Icons.history_edu_outlined,
      selectedIcon: Icons.history_edu_rounded,
    ),
    SidebarItem(
      label: 'Approvals',
      icon: Icons.account_tree_outlined,
      selectedIcon: Icons.account_tree_rounded,
    ),
    SidebarItem(
      label: 'Pulse Surveys',
      icon: Icons.poll_outlined,
      selectedIcon: Icons.poll_rounded,
    ),
    SidebarItem(
      label: 'Org Chart',
      icon: Icons.hub_outlined,
      selectedIcon: Icons.hub_rounded,
    ),
    SidebarItem(
      label: 'Business Travel',
      icon: Icons.flight_takeoff_outlined,
      selectedIcon: Icons.flight_takeoff_rounded,
    ),
    SidebarItem(
      label: 'Offline Sync',
      icon: Icons.sync_outlined,
      selectedIcon: Icons.sync_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final officeId = context.read<OfficeProvider>().selectedOffice?.id;
      final ops = context.read<OfficeOpsProvider>();
      ops.loadOfficeDashboard(officeId: officeId);
      ops.loadNotifications();
      context.read<EmployeeProvider>().loadEmployees(officeId: officeId);
    });
  }

  Future<void> _handleLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Logout',
      message:
          'Sign out of the Office Dashboard and return to login selection?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !mounted) return;

    await context.read<AuthProvider>().logout();
    if (!mounted) return;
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
    final activeOffice = context.watch<OfficeProvider>().selectedOffice;
    final officeId = activeOffice?.id ?? 'off-1';
    final officeName = activeOffice?.name ?? 'Headquarters (India)';

    final sidebar = OmsSidebar(
      items: _navItems,
      selectedIndex: _selectedIndex,
      onSelect: _selectSection,
      onLogout: _handleLogout,
      portalLabel: 'EMPLOYEE PORTAL',
      isLightTheme: true,
    );

    final titles = [
      ('Dashboard', null),
      ('My Profile', 'Personal and employment details'),
      ('Attendance', 'Check-ins and monthly attendance'),
      ('My Leaves', 'Leave balance and applications'),
      ('My Tasks', 'Assigned and upcoming work'),
      ('Meetings', 'Upcoming meetings and calls'),
      ('Shifts & Team', 'Office employees and shift schedules'),
      ('Notices', 'Organization announcements'),
      ('Settings', 'Account and workspace preferences'),
      ('Remote & Hybrid Work', 'WFH requests & hybrid schedules'),
      ('Leave Policies & Accruals', 'Accrual ledger & leave rules'),
      ('Projects & Sprints', 'Project boards & sprint tasks'),
      ('Timesheets', 'Log daily & project work hours'),
      ('My Onboarding', 'Joining checklists & tasks'),
      ('Performance & OKRs', 'Goals, OKRs & appraisals'),
      ('Training & Compliance', 'Enrolled courses & assessments'),
      ('My Payslips', 'Monthly salary & payslip history'),
      ('Expenses & Claims', 'Submit & track reimbursements'),
      ('IT Helpdesk', 'Raise and track support tickets'),
      ('Desks & Rooms', 'Book hot desks & meeting rooms'),
      ('Supplies & Pantry', 'Request office & pantry supplies'),
      ('Facility Maintenance', 'Report office facility issues'),
      ('Docs & E-Signatures', 'Document versions & e-sign requests'),
      ('Approvals', 'Pending & submitted approvals'),
      ('Pulse Surveys', 'Share feedback & survey responses'),
      ('Organization Chart', 'Team & reporting hierarchy'),
      ('Business Travel', 'Submit & track travel requests'),
      ('Offline Check-In Sync', 'Queue & sync offline punches'),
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
                  userRole: auth.currentUser?.role ?? 'Employee',
                  showMenuButton: !isDesktop,
                  showSearch: _selectedIndex == 0,
                  searchHint: 'Search...',
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onOpenSettings: () => _selectSection(8),
                  onSwitchOffice: widget.onSwitchOffice,
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildBody(officeId, officeName),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String officeId, String officeName) {
    switch (_selectedIndex) {
      case 0:
        return _EmployeeOverview(
          officeId: officeId,
          officeName: officeName,
          onNavigateSection: _selectSection,
        );
      case 1:
        return SettingsScreen(
          isSuperAdmin: false,
          activeOfficeName: officeName,
          onSwitchOffice: widget.onSwitchOffice,
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AttendanceModuleView(isAdmin: false, officeId: officeId),
            const SizedBox(height: 24),
            GeoBiometricView(isAdmin: false, officeId: officeId),
          ],
        );
      case 3:
        return LeavesModuleView(isAdmin: false, officeId: officeId);
      case 4:
        return TasksModuleView(isAdmin: false, officeId: officeId);
      case 5:
        return MeetingsModuleView(isAdmin: false, officeId: officeId);
      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShiftsRosterModuleView(isAdmin: false, officeId: officeId),
            const SizedBox(height: 24),
            const EmployeesScreen(),
          ],
        );
      case 7:
        return NoticesModuleView(isAdmin: false, officeId: officeId);
      case 8:
        return SettingsScreen(
          isSuperAdmin: false,
          activeOfficeName: officeName,
          onSwitchOffice: widget.onSwitchOffice,
        );
      case 9:
        return RemoteWorkView(isAdmin: false, officeId: officeId);
      case 10:
        return LeavePoliciesView(isAdmin: false, officeId: officeId);
      case 11:
        return ProjectsSprintsView(isAdmin: false, officeId: officeId);
      case 12:
        return TimesheetsView(isAdmin: false, officeId: officeId);
      case 13:
        return OnboardingOffboardingView(isAdmin: false, officeId: officeId);
      case 14:
        return PerformanceOkrsView(isAdmin: false, officeId: officeId);
      case 15:
        return TrainingComplianceView(isAdmin: false, officeId: officeId);
      case 16:
        return PayrollView(isAdmin: false, officeId: officeId);
      case 17:
        return ExpensesView(isAdmin: false, officeId: officeId);
      case 18:
        return HelpdeskView(isAdmin: false, officeId: officeId);
      case 19:
        return DesksBookingView(isAdmin: false, officeId: officeId);
      case 20:
        return SuppliesPantryView(isAdmin: false, officeId: officeId);
      case 21:
        return FacilitiesVendorsView(isAdmin: false, officeId: officeId);
      case 22:
        return DocVersioningEsignView(officeId: officeId);
      case 23:
        return ApprovalsWorkflowView(isAdmin: false, officeId: officeId);
      case 24:
        return SurveysEngagementView(isAdmin: false, officeId: officeId);
      case 25:
        return OrgChartView(officeId: officeId);
      case 26:
        return TravelFleetView(isAdmin: false, officeId: officeId);
      case 27:
        return OfflineSyncView(officeId: officeId);
      default:
        return SettingsScreen(
          isSuperAdmin: false,
          activeOfficeName: officeName,
          onSwitchOffice: widget.onSwitchOffice,
        );
    }
  }
}

class _EmployeeOverview extends StatelessWidget {
  final String officeId;
  final String officeName;
  final ValueChanged<int> onNavigateSection;

  const _EmployeeOverview({
    required this.officeId,
    required this.officeName,
    required this.onNavigateSection,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ops = context.watch<OfficeOpsProvider>();
    final summary = ops.dashboardSummary;
    final firstName = auth.currentUserName.split(' ').first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome back, $firstName!',
          style: const TextStyle(
            fontSize: 34,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: AppColors.darkBlue,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Workspace: $officeName',
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _AttendanceCard(
                officeId: officeId,
                todayAttendance: summary?.todayAttendance,
                onNavigate: () => onNavigateSection(2),
              ),
              _AttendancePercentageCard(
                percentage: summary?.attendancePercentage ?? 92,
              ),
              _PendingTasksCard(
                tasks: summary?.pendingTasks ?? const [],
                onNavigate: () => onNavigateSection(4),
              ),
            ];
            final width = constraints.maxWidth;
            final columns = width >= 1120 ? 3 : (width >= 650 ? 2 : 1);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cards.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: 236,
              ),
              itemBuilder: (_, index) => cards[index],
            );
          },
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 900;
            final meetings = _UpcomingMeetingsCard(
              meetings: summary?.upcomingMeetings ?? const [],
              onNavigate: () => onNavigateSection(5),
            );
            final leaves = _LeaveBalanceCard(
              balance: summary?.leaveBalance ??
                  const LeaveBalanceModel(
                    casualUsed: 0,
                    casualTotal: 10,
                    sickUsed: 0,
                    sickTotal: 6,
                  ),
              onNavigate: () => onNavigateSection(3),
            );
            if (sideBySide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: meetings),
                  const SizedBox(width: 16),
                  Expanded(flex: 1, child: leaves),
                ],
              );
            }
            return Column(
              children: [
                meetings,
                const SizedBox(height: 16),
                leaves,
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        _RecentNoticesCard(
          notices: summary?.recentNotices ?? const [],
          onNavigate: () => onNavigateSection(7),
        ),
      ],
    );
  }
}

class _EmployeePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlighted;

  const _EmployeePanel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? AppColors.primaryBlue : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkBlue.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  final String officeId;
  final AttendanceModel? todayAttendance;
  final VoidCallback onNavigate;

  const _AttendanceCard({
    required this.officeId,
    required this.todayAttendance,
    required this.onNavigate,
  });

  String _formatClock(DateTime? dt) {
    if (dt == null) return '-- : --';
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:$m $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final hasIn = todayAttendance?.checkInTime != null;
    final hasOut = todayAttendance?.checkOutTime != null;

    return _EmployeePanel(
      highlighted: true,
      onTap: onNavigate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 32, color: AppColors.primaryBlue),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Today's Attendance",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('●  Check-In',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(_formatClock(todayAttendance?.checkInTime),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(
                        hasIn ? (todayAttendance?.status ?? 'On Time') : 'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: hasIn
                              ? AppColors.successGreen
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('●  Check-Out',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(_formatClock(todayAttendance?.checkOutTime),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(
                        hasOut ? 'Done' : 'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: hasOut
                              ? AppColors.successGreen
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              onPressed: hasOut
                  ? onNavigate
                  : () async {
                      final ops = context.read<OfficeOpsProvider>();
                      final ok = hasIn
                          ? await ops.checkOut(officeId: officeId)
                          : await ops.checkIn(officeId: officeId);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? (hasIn
                                  ? 'Checked out successfully'
                                  : 'Checked in successfully')
                              : (ops.lastError ?? 'Attendance update failed')),
                          backgroundColor: ok
                              ? AppColors.successGreen
                              : AppColors.dangerRed,
                        ),
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                hasOut
                    ? 'Attendance Completed'
                    : (hasIn ? 'Check-Out Now' : 'Check-In Now'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendancePercentageCard extends StatelessWidget {
  final int percentage;

  const _AttendancePercentageCard({required this.percentage});

  @override
  Widget build(BuildContext context) {
    final pct = percentage.clamp(0, 100);
    return _EmployeePanel(
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Attendance Percentage',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: pct / 100.0,
                    strokeWidth: 8,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryBlue),
                  ),
                ),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkBlue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('This Month',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(
            '$pct% synced with Neon DB',
            style: const TextStyle(fontSize: 11, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _PendingTasksCard extends StatelessWidget {
  final List<TaskModel> tasks;
  final VoidCallback onNavigate;

  const _PendingTasksCard({
    required this.tasks,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final top = tasks.take(3).toList();
    return _EmployeePanel(
      onTap: onNavigate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.view_list_rounded, size: 28, color: Color(0xFFE59A23)),
              SizedBox(width: 10),
              Text(
                'Pending Tasks',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (top.isEmpty)
            const Text('No pending tasks right now.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            for (final t in top) ...[
              Text('•  ${t.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              Text('   ${t.priority} • Due ${t.dueDate ?? 'TBD'}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
            ],
          const Spacer(),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onNavigate,
              child: const Text('View all →'),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingMeetingsCard extends StatelessWidget {
  final List<MeetingModel> meetings;
  final VoidCallback onNavigate;

  const _UpcomingMeetingsCard({
    required this.meetings,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final top = meetings.take(3).toList();
    return _EmployeePanel(
      onTap: onNavigate,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_month_rounded,
                  size: 24, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Upcoming Meetings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (top.isEmpty)
            const Text('No upcoming meetings scheduled.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 620;
                final items = top
                    .map((m) => _MeetingItem(
                          title: m.title,
                          time: m.timeSlot,
                          detail: m.locationOrDetail,
                          accent: m.highlighted,
                        ))
                    .toList();
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: items
                        .map((meeting) => Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: meeting,
                              ),
                            ))
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final meeting in items) ...[
                      meeting,
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MeetingItem extends StatelessWidget {
  final String title;
  final String time;
  final String detail;
  final bool accent;

  const _MeetingItem({
    required this.title,
    required this.time,
    required this.detail,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: accent
            ? const Border(
                left: BorderSide(color: AppColors.primaryBlue, width: 4),
              )
            : null,
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(time,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _LeaveBalanceCard extends StatelessWidget {
  final LeaveBalanceModel balance;
  final VoidCallback onNavigate;

  const _LeaveBalanceCard({
    required this.balance,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final casualRemaining = (balance.casualTotal - balance.casualUsed)
        .clamp(0, balance.casualTotal);
    final sickRemaining =
        (balance.sickTotal - balance.sickUsed).clamp(0, balance.sickTotal);
    final casualRatio =
        balance.casualTotal == 0 ? 0.0 : casualRemaining / balance.casualTotal;
    final sickRatio =
        balance.sickTotal == 0 ? 0.0 : sickRemaining / balance.sickTotal;

    return _EmployeePanel(
      onTap: onNavigate,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(Icons.eco_outlined, size: 24, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Leave Balance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Casual Leave',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text('$casualRemaining/${balance.casualTotal} Days',
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: casualRatio,
            minHeight: 7,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
          const SizedBox(height: 12),
          const Text('Sick Leave',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text('$sickRemaining/${balance.sickTotal} Days',
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: sickRatio,
            minHeight: 7,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
          const SizedBox(height: 10),
          Text(
            'Policy: ${balance.casualTotal} Casual, ${balance.sickTotal} Sick per year',
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RecentNoticesCard extends StatelessWidget {
  final List<NoticeModel> notices;
  final VoidCallback onNavigate;

  const _RecentNoticesCard({
    required this.notices,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final top = notices.take(3).toList();
    return _EmployeePanel(
      onTap: onNavigate,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.campaign_outlined,
                  size: 24, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Recent Notices',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (top.isEmpty)
            const Text('No recent notices.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final items = top
                    .map((n) => _NoticeItem(
                          title: n.title,
                          detail: n.detail,
                          time: Formatters.relativeTime(n.publishedAt),
                        ))
                    .toList();
                final wide = constraints.maxWidth >= 700;
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: items
                        .map((notice) => Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: notice,
                              ),
                            ))
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final notice in items) ...[
                      notice,
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onNavigate,
              child: const Text('View all Notices →'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeItem extends StatelessWidget {
  final String title;
  final String detail;
  final String time;

  const _NoticeItem({
    required this.title,
    required this.detail,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 5),
          decoration: const BoxDecoration(
            color: AppColors.primaryBlue,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(detail,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textPrimary),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(time,
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}
