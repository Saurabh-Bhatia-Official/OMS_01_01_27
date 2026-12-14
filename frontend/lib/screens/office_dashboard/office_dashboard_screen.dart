import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/employees/employees_screen.dart';
import 'package:oms_frontend/screens/settings/settings_screen.dart';
import 'package:oms_frontend/widgets/app_header.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:provider/provider.dart';

/// Screen 7: Office Dashboard for Normal Users with Attendance, Leaves, Tasks, Meetings, Shifts/Employees, and Settings.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final officeId = context.read<OfficeProvider>().selectedOffice?.id;
      context.read<OfficeOpsProvider>()
        ..loadOfficeDashboard(officeId: officeId)
        ..fetchAttendanceHistory()
        ..fetchLeaves();
      context.read<EmployeeProvider>().fetchEmployees(officeId: officeId);
    });
  }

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
      label: 'Shifts & Team',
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
  ];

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
      ('Shifts & Team', 'Employee records and shift assignments'),
      ('Notices', 'Organization announcements'),
      ('Settings', 'Account and workspace preferences'),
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
        return _AttendanceSection(officeId: officeId);
      case 3:
        return _LeavesSection(officeId: officeId);
      case 4:
        return _TasksSection(officeId: officeId);
      case 5:
        return const _MeetingsSection();
      case 6:
        return const EmployeesScreen();
      case 7:
        return const _NoticesSection();
      case 8:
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
    final summary = ops.summary;
    final firstName = auth.currentUserName.split(' ').first;
    final today = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final dateLabel = '${today.day} ${months[today.month - 1]} ${today.year}';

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
          "$officeName • $dateLabel",
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
          ),
        ),
        if (ops.isLoading && summary == null) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ],
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _AttendanceCard(
                officeId: officeId,
                attendance: summary?.todayAttendance,
                onNavigate: () => onNavigateSection(2),
              ),
              _AttendancePercentageCard(
                percentage: summary?.attendancePercentage ?? 0,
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
                mainAxisExtent: 222,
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
                      casualUsed: 0, casualTotal: 10, sickUsed: 0, sickTotal: 6),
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
  final AttendanceModel? attendance;
  final VoidCallback onNavigate;

  const _AttendanceCard({
    required this.officeId,
    required this.attendance,
    required this.onNavigate,
  });

  String _formatTime(DateTime? dt) {
    if (dt == null) return '-- : --';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final checkedIn = attendance?.checkInTime != null;
    final checkedOut = attendance?.checkOutTime != null;

    return _EmployeePanel(
      highlighted: true,
      onTap: onNavigate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 28, color: AppColors.primaryBlue),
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
          const SizedBox(height: 12),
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
                      Text(_formatTime(attendance?.checkInTime),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(
                        checkedIn ? (attendance?.status ?? 'On Time') : 'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: checkedIn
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
                      Text(_formatTime(attendance?.checkOutTime),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(
                        checkedOut ? 'Completed' : 'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: checkedOut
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
              onPressed: checkedOut
                  ? onNavigate
                  : () async {
                      final ops = context.read<OfficeOpsProvider>();
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = checkedIn
                          ? await ops.checkOut(officeId: officeId)
                          : await ops.checkIn(officeId: officeId);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? (checkedIn
                                  ? 'Checked out successfully'
                                  : 'Checked in successfully')
                              : (ops.errorMessage ?? 'Action failed')),
                          backgroundColor:
                              ok ? AppColors.successGreen : AppColors.dangerRed,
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
                checkedOut
                    ? 'Shift Completed'
                    : (checkedIn ? 'Check-Out Now' : 'Check-In Now'),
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
                    value: (percentage.clamp(0, 100)) / 100.0,
                    strokeWidth: 8,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryBlue),
                  ),
                ),
                Text(
                  '$percentage%',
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
          const Text(
            'Synced with PostgreSQL',
            style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _PendingTasksCard extends StatelessWidget {
  final List<OfficeTaskModel> tasks;
  final VoidCallback onNavigate;

  const _PendingTasksCard({required this.tasks, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final visible = tasks.take(3).toList();
    return _EmployeePanel(
      onTap: onNavigate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.view_list_rounded, size: 26, color: Color(0xFFE59A23)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pending Tasks',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const Text('No pending tasks right now.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            for (final task in visible) ...[
              Text('•  ${task.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              Text('   ${task.status} • ${task.priority}',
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
  final List<OfficeMeetingModel> meetings;
  final VoidCallback onNavigate;

  const _UpcomingMeetingsCard(
      {required this.meetings, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final visible = meetings.take(3).toList();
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
          if (visible.isEmpty)
            const Text('No upcoming meetings scheduled.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 620;
                final items = visible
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

  const _LeaveBalanceCard({required this.balance, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final casualRemaining = (balance.casualTotal - balance.casualUsed).clamp(0, balance.casualTotal);
    final sickRemaining = (balance.sickTotal - balance.sickUsed).clamp(0, balance.sickTotal);
    return _EmployeePanel(
      onTap: onNavigate,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(Icons.eco_outlined, size: 22, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Leave Balance',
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
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: balance.casualTotal == 0 ? 0 : casualRemaining / balance.casualTotal,
            minHeight: 7,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
          const SizedBox(height: 12),
          const Text('Sick Leave',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text('$sickRemaining/${balance.sickTotal} Days',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: balance.sickTotal == 0 ? 0 : sickRemaining / balance.sickTotal,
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
  final List<OfficeNoticeModel> notices;
  final VoidCallback onNavigate;

  const _RecentNoticesCard({required this.notices, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final visible = notices.take(3).toList();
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
          if (visible.isEmpty)
            const Text('No notices published.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final items = visible
                    .map((n) => _NoticeItem(
                          title: n.title,
                          detail: n.detail,
                          time:
                              '${n.publishedAt.day}/${n.publishedAt.month}/${n.publishedAt.year}',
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

class _AttendanceSection extends StatelessWidget {
  final String officeId;
  const _AttendanceSection({required this.officeId});

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final records = ops.attendanceHistory;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Attendance History',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final today = ops.summary?.todayAttendance;
                  final ok = today?.checkInTime == null
                      ? await ops.checkIn(officeId: officeId)
                      : await ops.checkOut(officeId: officeId);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Attendance recorded'
                          : (ops.errorMessage ?? 'Action failed')),
                      backgroundColor:
                          ok ? AppColors.successGreen : AppColors.dangerRed,
                    ),
                  );
                },
                icon: const Icon(Icons.fingerprint_rounded, size: 18),
                label: Text(ops.summary?.todayAttendance?.checkInTime == null
                    ? 'Check In'
                    : 'Check Out'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (records.isEmpty)
            const Text('No attendance records yet.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, idx) {
                final r = records[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded,
                      color: AppColors.primaryBlue),
                  title: Text(
                      '${r.workDate.year}-${r.workDate.month.toString().padLeft(2, '0')}-${r.workDate.day.toString().padLeft(2, '0')}'),
                  subtitle: Text(
                      'Status: ${r.status} • In: ${r.checkInTime?.toString().substring(11, 16) ?? '--'} • Out: ${r.checkOutTime?.toString().substring(11, 16) ?? '--'}'),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LeavesSection extends StatelessWidget {
  final String officeId;
  const _LeavesSection({required this.officeId});

  void _openApplyLeave(BuildContext context) {
    final reasonCtrl = TextEditingController();
    String leaveType = 'Casual Leave';
    Uint8List? attachmentBytes;
    String? attachmentName;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Apply for Leave'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: leaveType,
                  decoration: const InputDecoration(labelText: 'Leave Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Casual Leave', child: Text('Casual Leave')),
                    DropdownMenuItem(
                        value: 'Sick Leave', child: Text('Sick Leave')),
                    DropdownMenuItem(
                        value: 'Earned Leave', child: Text('Earned Leave')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => leaveType = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'Provide leave reason...',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        attachmentName ?? 'Optional supporting document',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg'],
                          withData: true,
                        );
                        if (res != null &&
                            res.files.isNotEmpty &&
                            res.files.first.bytes != null) {
                          setState(() {
                            attachmentBytes = res.files.first.bytes;
                            attachmentName = res.files.first.name;
                          });
                        }
                      },
                      icon: const Icon(Icons.attach_file_rounded, size: 16),
                      label: const Text('Attach'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reasonCtrl.text.trim().isEmpty) return;
                final ops = context.read<OfficeOpsProvider>();
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(ctx).pop();
                final created = await ops.applyLeave(
                  officeId: officeId,
                  leaveType: leaveType,
                  startDate: DateTime.now(),
                  endDate: DateTime.now(),
                  reason: reasonCtrl.text,
                  attachmentBytes: attachmentBytes,
                  attachmentFilename: attachmentName,
                );
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(created != null
                        ? 'Leave request submitted'
                        : (ops.errorMessage ?? 'Failed to submit leave')),
                    backgroundColor: created != null
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final leaves = ops.leaves;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('My Leave Applications',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              ElevatedButton.icon(
                onPressed: () => _openApplyLeave(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Apply Leave'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (leaves.isEmpty)
            const Text('No leave applications found.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: leaves.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, idx) {
                final l = leaves[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined,
                      color: AppColors.primaryBlue),
                  title: Text('${l.leaveType} (${l.daysCount} day(s))'),
                  subtitle: Text('${l.reason} • Status: ${l.status}'),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _TasksSection extends StatelessWidget {
  final String officeId;
  const _TasksSection({required this.officeId});

  void _openAddTask(BuildContext context) {
    final titleCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Task'),
        content: TextField(
          controller: titleCtrl,
          decoration: const InputDecoration(
            labelText: 'Task Title',
            hintText: 'e.g. Submit weekly attendance audit',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final ops = context.read<OfficeOpsProvider>();
              Navigator.of(ctx).pop();
              await ops.createTask(officeId: officeId, title: titleCtrl.text);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ).whenComplete(titleCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final tasks = ops.summary?.pendingTasks ?? const [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Assigned Tasks',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              ElevatedButton.icon(
                onPressed: () => _openAddTask(context),
                icon: const Icon(Icons.add_task_rounded, size: 18),
                label: const Text('New Task'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (tasks.isEmpty)
            const Text('No tasks found for this office.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, idx) {
                final t = tasks[idx];
                final done = t.status == 'Completed';
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: done,
                  title: Text(t.title),
                  subtitle: Text('${t.priority} • ${t.status}'),
                  onChanged: (_) => ops.toggleTaskStatus(
                      t.id, done ? 'Pending' : 'Completed', officeId),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MeetingsSection extends StatelessWidget {
  const _MeetingsSection();

  @override
  Widget build(BuildContext context) {
    final meetings =
        context.watch<OfficeOpsProvider>().summary?.upcomingMeetings ??
            const [];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Upcoming Meetings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (meetings.isEmpty)
            const Text('No meetings scheduled.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: meetings.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, idx) {
                final m = meetings[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.desktop_windows_rounded,
                      color: AppColors.primaryBlue),
                  title: Text(m.title),
                  subtitle: Text('${m.timeSlot} • ${m.locationOrDetail}'),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _NoticesSection extends StatelessWidget {
  const _NoticesSection();

  @override
  Widget build(BuildContext context) {
    final notices =
        context.watch<OfficeOpsProvider>().summary?.recentNotices ?? const [];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Organization Notices',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (notices.isEmpty)
            const Text('No notices available.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: notices.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, idx) {
                final n = notices[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.campaign_rounded,
                      color: AppColors.primaryBlue),
                  title: Text(n.title),
                  subtitle: Text(n.detail),
                );
              },
            ),
        ],
      ),
    );
  }
}
