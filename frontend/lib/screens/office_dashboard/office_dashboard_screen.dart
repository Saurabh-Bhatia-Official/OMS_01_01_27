import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/settings/settings_screen.dart';
import 'package:oms_frontend/widgets/app_header.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/sidebar.dart';
import 'package:provider/provider.dart';

/// Screen 7: Office Dashboard for Normal Users with Employee Records, Reports, and Settings.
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
    final activeOffice = context.watch<OfficeProvider>().selectedOffice;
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
      ('Shifts', 'Current and upcoming shift schedule'),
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
                  userRole: 'Employee',
                  showMenuButton: !isDesktop,
                  showSearch: _selectedIndex == 0,
                  searchHint: 'Search...',
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onOpenSettings: () => _selectSection(3),
                  onSwitchOffice: widget.onSwitchOffice,
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildBody(officeName),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String officeName) {
    switch (_selectedIndex) {
      case 0:
        return _EmployeeOverview(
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
        return const _EmployeePlaceholder(
          title: 'Attendance',
          icon: Icons.calendar_month_rounded,
          message: 'Your attendance check-ins and monthly percentage.',
        );
      case 3:
        return const _EmployeePlaceholder(
          title: 'My Leaves',
          icon: Icons.description_rounded,
          message: 'Review your leave balance and submit applications.',
        );
      case 4:
        return const _EmployeePlaceholder(
          title: 'My Tasks',
          icon: Icons.task_alt_rounded,
          message: 'View assigned tasks, deadlines, and weekly reports.',
        );
      case 5:
        return const _EmployeePlaceholder(
          title: 'Meetings',
          icon: Icons.desktop_windows_rounded,
          message: 'View your upcoming calls and meetings.',
        );
      case 6:
        return const _EmployeePlaceholder(
          title: 'Shifts',
          icon: Icons.schedule_rounded,
          message: 'Check your current and upcoming shift schedule.',
        );
      case 7:
        return const _EmployeePlaceholder(
          title: 'Recent Notices',
          icon: Icons.notifications_rounded,
          message: 'Read important organization announcements.',
        );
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
  final String officeName;
  final ValueChanged<int> onNavigateSection;

  const _EmployeeOverview({
    required this.officeName,
    required this.onNavigateSection,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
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
        const Text(
          "Here's what's happening today - Monday, 14 Oct 2024",
          style: TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _AttendanceCard(onNavigate: () => onNavigateSection(2)),
              const _AttendancePercentageCard(),
              _PendingTasksCard(onNavigate: () => onNavigateSection(4)),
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
                mainAxisExtent: 206,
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
              onNavigate: () => onNavigateSection(5),
            );
            final leaves = _LeaveBalanceCard(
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
        _RecentNoticesCard(onNavigate: () => onNavigateSection(7)),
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
  final VoidCallback onNavigate;

  const _AttendanceCard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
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
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('●  Check-In',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      SizedBox(height: 5),
                      Text('09:05 AM',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      SizedBox(height: 5),
                      Text('On Time',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.successGreen,
                              fontWeight: FontWeight.w700)),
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
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('●  Check-Out',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      SizedBox(height: 5),
                      Text('-- : --',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      SizedBox(height: 5),
                      Text('Pending',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700)),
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
              onPressed: onNavigate,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Check-Out Now'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendancePercentageCard extends StatelessWidget {
  const _AttendancePercentageCard();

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
                const SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: 0.92,
                    strokeWidth: 8,
                    backgroundColor: AppColors.border,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                ),
                const Text(
                  '92%',
                  style: TextStyle(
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
            '92%  +4.2% from last month ↑',
            style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _PendingTasksCard extends StatelessWidget {
  final VoidCallback onNavigate;

  const _PendingTasksCard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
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
          const Text('•  Submit weekly report',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const Text('   Due Today',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 9),
          const Text('•  Update project documentation',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const Text('   Due Oct 16',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 9),
          const Text('•  Review team proposal',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const Text('   Due Oct 18',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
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
  final VoidCallback onNavigate;

  const _UpcomingMeetingsCard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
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
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 620;
              final meetings = [
                _MeetingItem(
                  title: 'Team Stand-up Meeting',
                  time: '10:30 AM – 11:00 AM',
                  detail: 'Conference Room A',
                  accent: true,
                ),
                const _MeetingItem(
                  title: 'Client Review Call',
                  time: '02:00 PM – 03:00 PM',
                  detail: '4 Participants',
                  accent: false,
                ),
                const _MeetingItem(
                  title: 'Sprint Planning',
                  time: '04:00 PM – 05:00 PM',
                  detail: 'Today',
                  accent: false,
                ),
              ];
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: meetings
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
                  for (final meeting in meetings) ...[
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
  final VoidCallback onNavigate;

  const _LeaveBalanceCard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return _EmployeePanel(
      onTap: onNavigate,
      padding: const EdgeInsets.all(16),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.eco_outlined, size: 24, color: AppColors.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Leave Balance',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Text('Casual Leave',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text('6/10 Days',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          SizedBox(height: 6),
          LinearProgressIndicator(
            value: 0.6,
            minHeight: 7,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
          SizedBox(height: 12),
          Text('Sick Leave',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text('4/6 Days',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          SizedBox(height: 6),
          LinearProgressIndicator(
            value: 0.66,
            minHeight: 7,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation(AppColors.primaryBlue),
          ),
          SizedBox(height: 10),
          Text('Policy: 10 Casual, 6 Sick per year',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _RecentNoticesCard extends StatelessWidget {
  final VoidCallback onNavigate;

  const _RecentNoticesCard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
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
          LayoutBuilder(
            builder: (context, constraints) {
              final notices = [
                const _NoticeItem(
                  title: 'Holiday Notice',
                  detail: 'Office will remain closed on 31st Oct for Diwali.',
                  time: 'Today • 09:00 AM',
                ),
                const _NoticeItem(
                  title: 'Policy Update',
                  detail: 'Updated WFH policy is now available.',
                  time: 'Yesterday • 04:30 PM',
                ),
                const _NoticeItem(
                  title: 'Training Session',
                  detail: 'Mandatory training scheduled for 20th Oct.',
                  time: '12 Oct • 02:15 PM',
                ),
              ];
              final wide = constraints.maxWidth >= 700;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: notices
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
                  for (final notice in notices) ...[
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

class _EmployeePlaceholder extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;

  const _EmployeePlaceholder({
    required this.title,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.lightBlue,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: AppColors.primaryBlue),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
