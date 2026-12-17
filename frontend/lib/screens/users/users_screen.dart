import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/models/user_model.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/screens/users/user_form_dialog.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// User directory listing, search, role/status filter, add, edit, and delete.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<UserProvider>().loadUsers();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openUserForm({UserModel? existing}) {
    final userProvider = context.read<UserProvider>();
    final officeProvider = context.read<OfficeProvider>();

    showDialog<void>(
      context: context,
      builder: (_) => UserFormDialog(
        existingUser: existing,
        onSave: (user) async {
          if (existing == null) {
            final created = await userProvider.addUser(user);
            if (!mounted) return;
            await officeProvider.refreshActivities();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(created != null
                    ? 'User "${created.fullName}" added to Neon DB'
                    : (userProvider.lastError ?? 'Failed to add user')),
                backgroundColor: created != null
                    ? AppColors.successGreen
                    : AppColors.dangerRed,
              ),
            );
          } else {
            final updated = await userProvider.updateUser(user);
            if (!mounted) return;
            await officeProvider.refreshActivities();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(updated != null
                    ? 'User "${updated.fullName}" updated'
                    : (userProvider.lastError ?? 'Failed to update user')),
                backgroundColor: updated != null
                    ? AppColors.primaryBlue
                    : AppColors.dangerRed,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _uploadAvatar(UserModel user) async {
    final picked = await pickSingleFilePayload(isImage: true);
    if (picked == null || !mounted) return;

    final provider = context.read<UserProvider>();
    final updated =
        await provider.uploadUserAvatar(user.id, picked.bytes, picked.name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(updated != null
            ? 'Avatar uploaded to Cloudinary for "${user.fullName}"'
            : (provider.lastError ?? 'Cloudinary avatar upload failed')),
        backgroundColor:
            updated != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  Future<void> _confirmDelete(UserModel user) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete User',
      message: 'Remove "${user.fullName}" (${user.username}) from OMS users?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    final userProvider = context.read<UserProvider>();
    final officeProvider = context.read<OfficeProvider>();
    final ok = await userProvider.deleteUser(user.id);
    if (!mounted) return;
    if (ok) {
      await officeProvider.refreshActivities();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'User "${user.fullName}" deleted'
            : (userProvider.lastError ?? 'Failed to delete user')),
        backgroundColor: AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();
    final users = provider.filteredUsers;
    final isMobile = Responsive.isMobile(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isMobile ? double.infinity : 280,
              child: TextField(
                controller: _searchController,
                onChanged: provider.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search users, email, office...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: provider.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            provider.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String>(
                  value: provider.roleFilter,
                  borderRadius: BorderRadius.circular(12),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Roles')),
                    DropdownMenuItem(
                        value: 'Super Admin', child: Text('Super Admin')),
                    DropdownMenuItem(
                        value: 'Office Admin', child: Text('Office Admin')),
                    DropdownMenuItem(value: 'Manager', child: Text('Manager')),
                    DropdownMenuItem(value: 'Staff', child: Text('Staff')),
                  ],
                  onChanged: (v) {
                    if (v != null) provider.setRoleFilter(v);
                  },
                ),
                DropdownButton<String>(
                  value: provider.statusFilter,
                  borderRadius: BorderRadius.circular(12),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Statuses')),
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                        value: 'Suspended', child: Text('Suspended')),
                  ],
                  onChanged: (v) {
                    if (v != null) provider.setStatusFilter(v);
                  },
                ),
                CustomButton(
                  label: 'Add User',
                  icon: Icons.person_add_rounded,
                  onPressed: () => _openUserForm(),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (users.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.person_search_rounded,
                    size: 46, color: AppColors.textMuted),
                const SizedBox(height: 10),
                const Text(
                  'No matching users found',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () {
                    _searchController.clear();
                    provider.clearFilters();
                  },
                  child: const Text('Clear Filters'),
                ),
              ],
            ),
          )
        else if (isMobile)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: users.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final user = users[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.fullName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _UserStatusPill(status: user.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.role} • ${user.officeName}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.email} • Active ${Formatters.relativeTime(user.lastLogin)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _openUserForm(existing: user),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit'),
                        ),
                        TextButton.icon(
                          onPressed: () => _confirmDelete(user),
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerRed),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 17),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(AppColors.lightBlue),
                horizontalMargin: 16,
                columnSpacing: 16,
                columns: const [
                  DataColumn(label: Text('User')),
                  DataColumn(label: Text('Username')),
                  DataColumn(label: Text('Role')),
                  DataColumn(label: Text('Office')),
                  DataColumn(label: Text('Last Active')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: users.map((user) {
                  return DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 170,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11.5, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(Text(user.username)),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            user.role,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 140,
                          child: Text(
                            user.officeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DataCell(Text(Formatters.relativeTime(user.lastLogin))),
                      DataCell(_UserStatusPill(status: user.status)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Upload avatar (Cloudinary)',
                              icon: Icon(
                                user.avatarUrl != null
                                    ? Icons.account_circle_rounded
                                    : Icons.add_a_photo_outlined,
                                color: user.avatarUrl != null
                                    ? AppColors.successGreen
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => _uploadAvatar(user),
                            ),
                            IconButton(
                              tooltip: 'Edit user',
                              icon: const Icon(Icons.edit_outlined,
                                  color: AppColors.primaryBlue, size: 20),
                              onPressed: () => _openUserForm(existing: user),
                            ),
                            IconButton(
                              tooltip: 'Delete user',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.dangerRed, size: 20),
                              onPressed: () => _confirmDelete(user),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}

class _UserStatusPill extends StatelessWidget {
  final String status;

  const _UserStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final active = status == 'Active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.lightGreen : AppColors.lightRed,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: active ? AppColors.successGreen : AppColors.dangerRed,
        ),
      ),
    );
  }
}
