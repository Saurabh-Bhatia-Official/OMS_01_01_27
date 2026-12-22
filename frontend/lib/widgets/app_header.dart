import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:provider/provider.dart';

/// Top application header with page title, global search, live notifications, and profile dropdown.
class AppHeader extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String userName;
  final String userRole;
  final bool showMenuButton;
  final VoidCallback? onMenuTap;
  final VoidCallback onOpenSettings;
  final VoidCallback onLogout;
  final VoidCallback? onSwitchOffice;
  final bool showSearch;
  final String searchHint;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.userName,
    required this.userRole,
    required this.showMenuButton,
    this.onMenuTap,
    required this.onOpenSettings,
    required this.onLogout,
    this.onSwitchOffice,
    this.showSearch = true,
    this.searchHint = 'Search employees, tasks, notices...',
  });

  @override
  State<AppHeader> createState() => _AppHeaderState();
}

class _AppHeaderState extends State<AppHeader> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runGlobalSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final ops = context.read<OfficeOpsProvider>();
    final hits = await ops.globalSearch(trimmed);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.primaryBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Search: "$trimmed" (${hits.length})',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          height: 320,
          child: hits.isEmpty
              ? const Center(
                  child: Text(
                    'No matching offices, employees, tasks, meetings, notices, or documents.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  itemCount: hits.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final h = hits[idx];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.lightBlue,
                        child: Text(
                          h.entityType.substring(0, 1),
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(h.title,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${h.entityType} • ${h.subtitle}',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: Text(h.status,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w600)),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openNotificationsDialog() {
    final ops = context.read<OfficeOpsProvider>();
    ops.loadNotifications();
    showDialog<void>(
      context: context,
      builder: (ctx) => Consumer<OfficeOpsProvider>(
        builder: (_, liveOps, __) {
          final items = liveOps.notifications;
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.notifications_active_outlined,
                    color: AppColors.primaryBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notifications (${liveOps.unreadNotificationsCount} unread)',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                if (liveOps.unreadNotificationsCount > 0)
                  TextButton(
                    onPressed: () => liveOps.markAllNotificationsRead(),
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            content: SizedBox(
              width: 460,
              height: 300,
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        'You are all caught up!',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final AppNotificationModel n = items[idx];
                        return ListTile(
                          tileColor: n.read
                              ? null
                              : AppColors.lightBlue.withValues(alpha: 0.35),
                          leading: Icon(
                            n.read
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_active_rounded,
                            color: n.read
                                ? AppColors.textMuted
                                : AppColors.primaryBlue,
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.read ? FontWeight.w600 : FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            '${n.message}\n${Formatters.relativeTime(n.createdAt)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          onTap: () {
                            if (!n.read) {
                              liveOps.markNotificationRead(n.id);
                            }
                          },
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = _initials(widget.userName);
    final unreadCount =
        context.watch<OfficeOpsProvider>().unreadNotificationsCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.divider),
        ),
      ),
      child: Row(
        children: [
          if (widget.showMenuButton) ...[
            IconButton(
              onPressed: widget.onMenuTap,
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Open navigation menu',
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.subtitle != null)
                  Text(
                    widget.subtitle!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (widget.showSearch && !widget.showMenuButton) ...[
            SizedBox(
              width: 240,
              height: 40,
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: _runGlobalSearch,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: IconButton(
                    icon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => _runGlobalSearch(_searchCtrl.text),
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          IconButton(
            tooltip: 'Notifications',
            onPressed: _openNotificationsDialog,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined,
                    color: AppColors.textSecondary),
                if (unreadCount > 0)
                  Positioned(
                    right: -5,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.dangerRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Profile menu',
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onSelected: (value) {
              if (value == 'settings') {
                widget.onOpenSettings();
              } else if (value == 'switch_office' &&
                  widget.onSwitchOffice != null) {
                widget.onSwitchOffice!();
              } else if (value == 'logout') {
                widget.onLogout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      widget.userRole,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              if (widget.onSwitchOffice != null)
                const PopupMenuItem<String>(
                  value: 'switch_office',
                  child: Row(
                    children: [
                      Icon(Icons.swap_horiz_rounded,
                          size: 18, color: AppColors.primaryBlue),
                      SizedBox(width: 10),
                      Text('Switch Office'),
                    ],
                  ),
                ),
              const PopupMenuItem<String>(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined,
                        size: 18, color: AppColors.textSecondary),
                    SizedBox(width: 10),
                    Text('Settings'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded,
                        size: 18, color: AppColors.dangerRed),
                    SizedBox(width: 10),
                    Text(
                      'Logout',
                      style: TextStyle(color: AppColors.dangerRed),
                    ),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: AppColors.primaryBlue,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!widget.showMenuButton) ...[
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.userName,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          widget.userRole,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
