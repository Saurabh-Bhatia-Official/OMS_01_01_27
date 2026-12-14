import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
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
      context.read<OfficeProvider>()
        ..loadSuperAdminDashboard()
        ..fetchOffices();
      context.read<UserProvider>().fetchUsers();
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
  ];

  Future<void> _handleLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Logout',
      message: 'Sign out of Super Admin Dashboard and return to login selection?',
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

    final sidebar = OmsSidebar(
      items: _navItems,
      selectedIndex: _selectedIndex,
      onSelect: _selectSection,
      onLogout: _handleLogout,
      portalLabel: 'SUPER ADMIN PORTAL',
    );

    final titles = [
      ('Super Admin Dashboard', 'Organization overview & live system metrics'),
      ('Offices Management', 'Add, edit, filter, and manage registered branches'),
      ('Users Management', 'Manage administrators, managers, and staff accounts'),
      ('Reports & Analytics', 'System-wide operational metrics and exports'),
      ('Settings', 'Workspace configuration and account preferences'),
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
      default:
        return const SettingsScreen(isSuperAdmin: true);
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
    final dash = officeProvider.dashboard;
    final cols = Responsive.dashboardGridColumns(context);

    final totalOffices = dash?.totalOffices ?? officeProvider.offices.length;
    final totalUsers = dash?.totalUsers ?? userProvider.users.length;
    final totalRecords = dash?.totalRecords ?? (totalOffices + totalUsers);

    final cards = [
      DashboardCard(
        title: 'Total Offices',
        value: Formatters.numberWithCommas(totalOffices),
        icon: Icons.apartment_rounded,
        accentColor: AppColors.primaryBlue,
        trendLabel: 'Active',
        onTap: () => onNavigateSection(1),
      ),
      DashboardCard(
        title: 'Total Users',
        value: Formatters.numberWithCommas(totalUsers),
        icon: Icons.people_alt_rounded,
        accentColor: AppColors.darkBlue,
        trendLabel: 'Synced',
        onTap: () => onNavigateSection(2),
      ),
      DashboardCard(
        title: 'Total Records',
        value: Formatters.numberWithCommas(totalRecords),
        icon: Icons.folder_copy_rounded,
        accentColor: const Color(0xFF2B78B5),
        trendLabel: 'PostgreSQL',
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
        if (officeProvider.isLoading && dash == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(),
          ),
        if (officeProvider.errorMessage != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightRed,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.dangerRed),
                const SizedBox(width: 8),
                Expanded(child: Text(officeProvider.errorMessage!)),
                TextButton(
                  onPressed: () => officeProvider.loadSuperAdminDashboard(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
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

        // Quick Actions + Recent Activity responsive layout
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 860;
            final quickPanel = _QuickAdminActions(
              onOpenOffices: () => onNavigateSection(1),
              onOpenUsers: () => onNavigateSection(2),
              onOpenReports: () => onNavigateSection(3),
            );
            final activityPanel = ActivityList(
              title: 'Recent Activity',
              activities: officeProvider.activities,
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
    final officeProvider = context.watch<OfficeProvider>();
    final offices = (officeProvider.dashboard?.topOffices.isNotEmpty ?? false)
        ? officeProvider.dashboard!.topOffices
        : officeProvider.offices.take(3).toList();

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
