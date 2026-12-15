import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/screens/employees/employees_screen.dart';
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
        return const _ModulePage(
          title: 'Attendance Management',
          icon: Icons.calendar_month_outlined,
          description:
              'Monitor employee attendance, daily check-ins, absences, and attendance trends.',
        );
      case 7:
        return const _ModulePage(
          title: 'Document Management',
          icon: Icons.folder_copy_outlined,
          description:
              'Organize, upload, categorize, and manage office documents centrally.',
        );
      case 8:
        return const _ModulePage(
          title: 'Notice & Announcement',
          icon: Icons.campaign_outlined,
          description:
              'Create and publish organization-wide notices and announcements.',
        );
      case 9:
        return const _ModulePage(
          title: 'Leave Management',
          icon: Icons.event_available_outlined,
          description:
              'Review leave requests, balances, approvals, and leave policies.',
        );
      case 10:
        return const _ModulePage(
          title: 'Task Management',
          icon: Icons.fact_check_outlined,
          description:
              'Assign, track, prioritize, and complete office tasks and activities.',
        );
      case 11:
        return const _ModulePage(
          title: 'Meetings / Shifts',
          icon: Icons.event_note_outlined,
          description:
              'Schedule meetings, manage shift rosters, and view upcoming assignments.',
        );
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
        value: Formatters.numberWithCommas(userProvider.totalUsersCount),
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

class _ModuleHub extends StatelessWidget {
  final ValueChanged<int> onNavigateSection;

  const _ModuleHub({required this.onNavigateSection});

  static const _modules = <_ModuleData>[
    _ModuleData('Dashboard', Icons.insert_chart_outlined_rounded, 0),
    _ModuleData('Employee\nRecords', Icons.badge_outlined, 5),
    _ModuleData('Attendance\nManagement', Icons.calendar_month_outlined, 6),
    _ModuleData('Document\nManagement', Icons.folder_copy_outlined, 7),
    _ModuleData('Notice /\nAnnouncement', Icons.campaign_outlined, 8),
    _ModuleData('Leave\nManagement', Icons.event_available_outlined, 9),
    _ModuleData('Task\nManagement', Icons.fact_check_outlined, 10),
    _ModuleData('Settings & Profile', Icons.manage_accounts_outlined, 4),
    _ModuleData('Reports', Icons.description_outlined, 3),
    _ModuleData('Meetings / Shifts', Icons.event_note_outlined, 11),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) =>
                AppColors.primaryGradient.createShader(bounds),
            child: const Text(
              'Office Management System - All Modules',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 27,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Centralized Platform for Managing Office Operations & Administration',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 760) {
                return _buildMobileGrid(context);
              }
              return _buildDesktopHub(context, constraints.maxWidth);
            },
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Scalable - Secure - Role-Based Access - Real-Time Updates',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.darkBlue,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileGrid(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width < 520 ? 2 : 3;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _modules.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 86,
      ),
      itemBuilder: (context, index) => _ModuleCard(
          module: _modules[index],
          onTap: () => _openModule(context, _modules[index])),
    );
  }

  Widget _buildDesktopHub(BuildContext context, double availableWidth) {
    final columns = availableWidth >= 900 ? 3 : 2;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _modules.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 86,
      ),
      itemBuilder: (context, index) => _ModuleCard(
        module: _modules[index],
        onTap: () => _openModule(context, _modules[index]),
      ),
    );
  }

  void _openModule(BuildContext context, _ModuleData module) {
    onNavigateSection(module.destination);
  }
}

class _ModulePage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;

  const _ModulePage({
    required this.title,
    required this.icon,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.white, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.82),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : (constraints.maxWidth >= 560 ? 2 : 1);
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 140,
              children: [
                _ModuleInfoCard(
                  icon: Icons.list_alt_rounded,
                  label: 'Overview',
                  value: 'Active',
                  color: AppColors.primaryBlue,
                ),
                _ModuleInfoCard(
                  icon: Icons.pending_actions_rounded,
                  label: 'Pending',
                  value: '12',
                  color: AppColors.warningAmber,
                ),
                _ModuleInfoCard(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Completed',
                  value: '48',
                  color: AppColors.successGreen,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ModuleInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ModuleInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleData {
  final String name;
  final IconData icon;
  final int destination;

  const _ModuleData(this.name, this.icon, this.destination);
}

class _ModuleCard extends StatelessWidget {
  final _ModuleData module;
  final VoidCallback onTap;

  const _ModuleCard({required this.module, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF6A93BC), width: 1.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                module.icon,
                size: 34,
                color: AppColors.darkBlue,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  module.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkBlue,
                    fontSize: 15,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleConnectorPainter extends CustomPainter {
  final double cardWidth;
  final double cardHeight;
  final Rect centerRect;
  final List<Offset> positions;

  const _ModuleConnectorPainter({
    required this.cardWidth,
    required this.cardHeight,
    required this.centerRect,
    required this.positions,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2D5E90)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (final position in positions) {
      final cardRect =
          Rect.fromLTWH(position.dx, position.dy, cardWidth, cardHeight);
      final cardCenter = cardRect.center;
      final centerCenter = centerRect.center;
      final start = _edgePoint(centerRect, cardCenter);
      final end = _edgePoint(cardRect, centerCenter);
      canvas.drawLine(start, end, paint);
    }
  }

  Offset _edgePoint(Rect rect, Offset toward) {
    final dx = toward.dx - rect.center.dx;
    final dy = toward.dy - rect.center.dy;
    if (dx.abs() > dy.abs()) {
      return Offset(
        rect.center.dx + (dx >= 0 ? rect.width / 2 : -rect.width / 2),
        rect.center.dy,
      );
    }
    return Offset(
      rect.center.dx,
      rect.center.dy + (dy >= 0 ? rect.height / 2 : -rect.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
