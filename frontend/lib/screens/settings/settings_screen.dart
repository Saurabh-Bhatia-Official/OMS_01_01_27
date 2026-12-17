import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/models/office_ops_models.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Modules 02, 12, 16 & 46: Profile/Emergency Contacts, Password Change,
/// Organization Working Calendar/Defaults, Granular RBAC Matrix & System Backups.
class SettingsScreen extends StatefulWidget {
  final bool isSuperAdmin;
  final String? activeOfficeName;
  final VoidCallback? onSwitchOffice;

  const SettingsScreen({
    super.key,
    required this.isSuperAdmin,
    this.activeOfficeName,
    this.onSwitchOffice,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedRbacRole = 'Manager';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ops = context.read<OfficeOpsProvider>();
      final officeId = context.read<OfficeProvider>().selectedOffice?.id;
      ops.loadWorkspaceSettings(officeId: officeId);
      if (widget.isSuperAdmin) {
        ops.loadRbacPermissions();
        ops.loadBackups();
      }
    });
  }

  Future<void> _uploadAvatar(BuildContext context) async {
    final picked = await pickSingleFilePayload(isImage: true);
    if (picked == null || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final updated = await auth.uploadMyAvatar(picked.bytes, picked.name);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(updated != null
            ? 'Profile photo uploaded to Cloudinary'
            : (auth.lastError ?? 'Failed to upload profile photo')),
        backgroundColor:
            updated != null ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  void _openEditProfileDialog() {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    final nameCtrl = TextEditingController(text: auth.currentUserName);
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final titleCtrl = TextEditingController(text: user?.jobTitle ?? '');
    final emNameCtrl =
        TextEditingController(text: user?.emergencyContactName ?? '');
    final emPhoneCtrl =
        TextEditingController(text: user?.emergencyContactPhone ?? '');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile & Emergency Contact'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Job Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emNameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Emergency Contact Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emPhoneCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Emergency Contact Phone'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ok = await auth.updateProfile(
                fullName: nameCtrl.text,
                phone: phoneCtrl.text,
                jobTitle: titleCtrl.text,
                emergencyContactName: emNameCtrl.text,
                emergencyContactPhone: emPhoneCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Profile updated in Neon DB'
                      : (auth.lastError ?? 'Failed to update profile')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ),
              );
            },
            child: const Text('Save Profile'),
          ),
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      phoneCtrl.dispose();
      titleCtrl.dispose();
      emNameCtrl.dispose();
      emPhoneCtrl.dispose();
    });
  }

  void _openChangePasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Account Password'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentCtrl,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Current Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'New Password (min 6 chars)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Confirm New Password'),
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
              if (newCtrl.text.length < 6 || newCtrl.text != confirmCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Passwords must match and be at least 6 characters.'),
                    backgroundColor: AppColors.dangerRed,
                  ),
                );
                return;
              }
              final auth = context.read<AuthProvider>();
              final ok = await auth.changePassword(
                currentPassword: currentCtrl.text,
                newPassword: newCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Password updated with BCrypt'
                      : (auth.lastError ?? 'Failed to update password')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ),
              );
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    ).whenComplete(() {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  void _openWorkspaceConfigDialog(WorkspaceSettingsModel? current) {
    final orgCtrl =
        TextEditingController(text: current?.organizationName ?? 'OMS Enterprise');
    final workCtrl = TextEditingController(
        text: current?.workingDays ?? 'MON,TUE,WED,THU,FRI');
    final weekendCtrl =
        TextEditingController(text: current?.weekendDays ?? 'SAT,SUN');
    final startCtrl =
        TextEditingController(text: current?.defaultShiftStart ?? '09:00');
    final endCtrl =
        TextEditingController(text: current?.defaultShiftEnd ?? '17:30');
    final graceCtrl = TextEditingController(
        text: '${current?.gracePeriodMinutes ?? 15}');
    final casualCtrl = TextEditingController(
        text: '${current?.defaultCasualLeaves ?? 10}');
    final sickCtrl =
        TextEditingController(text: '${current?.defaultSickLeaves ?? 6}');
    final retentionCtrl = TextEditingController(
        text: '${current?.backupRetentionDays ?? 30}');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Organization Calendar & Defaults'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: orgCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Organization Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: workCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Working Days (e.g. MON,TUE,WED,THU,FRI)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weekendCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Weekend Rules (e.g. SAT,SUN)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Shift Start'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: endCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Shift End'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: graceCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Grace (min)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: casualCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Casual Quota'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: sickCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Sick Quota'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: retentionCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Backup Retention (d)'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ops = context.read<OfficeOpsProvider>();
              final ok = await ops.saveWorkspaceSettings(
                organizationName: orgCtrl.text.trim(),
                workingDays: workCtrl.text.trim(),
                weekendDays: weekendCtrl.text.trim(),
                defaultShiftStart: startCtrl.text.trim(),
                defaultShiftEnd: endCtrl.text.trim(),
                gracePeriodMinutes: int.tryParse(graceCtrl.text.trim()) ?? 15,
                halfDayThresholdMinutes:
                    current?.halfDayThresholdMinutes ?? 120,
                defaultCasualLeaves: int.tryParse(casualCtrl.text.trim()) ?? 10,
                defaultSickLeaves: int.tryParse(sickCtrl.text.trim()) ?? 6,
                backupRetentionDays:
                    int.tryParse(retentionCtrl.text.trim()) ?? 30,
                autoDailyBackup: current?.autoDailyBackup ?? true,
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Workspace calendar & rules saved'
                      : (ops.lastError ?? 'Failed to save workspace config')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ),
              );
            },
            child: const Text('Save Defaults'),
          ),
        ],
      ),
    ).whenComplete(() {
      orgCtrl.dispose();
      workCtrl.dispose();
      weekendCtrl.dispose();
      startCtrl.dispose();
      endCtrl.dispose();
      graceCtrl.dispose();
      casualCtrl.dispose();
      sickCtrl.dispose();
      retentionCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ops = context.watch<OfficeOpsProvider>();
    final avatarUrl = auth.currentUser?.avatarUrl;
    final ws = ops.workspaceSettings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryBlue,
                backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                    ? NetworkImage(avatarUrl)
                    : null,
                child: (avatarUrl == null || avatarUrl.isEmpty)
                    ? Text(
                        auth.currentUserName.isNotEmpty
                            ? auth.currentUserName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      )
                    : null,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.currentUserName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    widget.isSuperAdmin
                        ? 'Super Administrator • ${auth.currentUserEmail}'
                        : 'Office Member (${widget.activeOfficeName ?? 'Headquarters'}) • ${auth.currentUserEmail}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (auth.currentUser?.emergencyContactName != null &&
                      auth.currentUser!.emergencyContactName!.isNotEmpty)
                    Text(
                      'Emergency: ${auth.currentUser!.emergencyContactName} (${auth.currentUser?.emergencyContactPhone ?? ''})',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _openEditProfileDialog,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Profile'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openChangePasswordDialog,
                    icon: const Icon(Icons.lock_reset_rounded, size: 18),
                    label: const Text('Password'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _uploadAvatar(context),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: const Text('Avatar'),
                  ),
                  if (!widget.isSuperAdmin && widget.onSwitchOffice != null)
                    OutlinedButton.icon(
                      onPressed: widget.onSwitchOffice,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Switch Office'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Material(
          color: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Workspace Preferences',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryBlue,
                  title: const Text('Email & Activity Alerts'),
                  subtitle: const Text(
                      'Show real-time notifications for office and staff updates'),
                  value: auth.emailNotifications,
                  onChanged: (v) =>
                      auth.updatePreference(emailNotifications: v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryBlue,
                  title: const Text('Shift & Meeting Reminders'),
                  subtitle: const Text(
                      'Notify managers 15 minutes before scheduled shift changes'),
                  value: auth.shiftReminders,
                  onChanged: (v) => auth.updatePreference(shiftReminders: v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryBlue,
                  title: const Text('Automated Cloud Sync'),
                  subtitle: const Text(
                      'Sync workspace preferences with Neon PostgreSQL'),
                  value: auth.autoBackup,
                  onChanged: (v) => auth.updatePreference(autoBackup: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Container(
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
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Organization Calendar, Weekend Rules & Defaults',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (widget.isSuperAdmin)
                    OutlinedButton.icon(
                      onPressed: () => _openWorkspaceConfigDialog(ws),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Configure Rules'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Working Days: ${ws?.workingDays ?? 'MON,TUE,WED,THU,FRI'} • Weekends: ${ws?.weekendDays ?? 'SAT,SUN'}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                'Default Shift: ${ws?.defaultShiftStart ?? '09:00'}–${ws?.defaultShiftEnd ?? '17:30'} • Grace Period: ${ws?.gracePeriodMinutes ?? 15} mins • Leaves: ${ws?.defaultCasualLeaves ?? 10} Casual / ${ws?.defaultSickLeaves ?? 6} Sick',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (widget.isSuperAdmin) ...[
          const SizedBox(height: 18),
          _RbacMatrixCard(
            selectedRole: _selectedRbacRole,
            onSelectRole: (r) => setState(() => _selectedRbacRole = r),
          ),
          const SizedBox(height: 18),
          const _BackupRecoveryCard(),
        ],
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync Cloud Data',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Reload live offices, users, and employee records from Neon PostgreSQL.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              CustomButton(
                label: 'Sync Now',
                icon: Icons.sync_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final officeProvider = context.read<OfficeProvider>();
                  final userProvider = context.read<UserProvider>();
                  final employeeProvider = context.read<EmployeeProvider>();
                  await Future.wait([
                    officeProvider.loadDashboardAndOffices(),
                    if (widget.isSuperAdmin) userProvider.loadUsers(),
                    employeeProvider.loadEmployees(
                        officeId: officeProvider.selectedOffice?.id),
                  ]);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Synchronized live data from Neon PostgreSQL'),
                      backgroundColor: AppColors.successGreen,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RbacMatrixCard extends StatelessWidget {
  final String selectedRole;
  final ValueChanged<String> onSelectRole;

  const _RbacMatrixCard({
    required this.selectedRole,
    required this.onSelectRole,
  });

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final allPerms = ops.rolePermissions;
    final roleNames = {
      'Super Admin',
      'Office Admin',
      'Manager',
      'Staff',
      ...allPerms.map((p) => p.roleName),
    }.toList();
    final currentPerms = allPerms
        .where((p) => p.roleName.toLowerCase() == selectedRole.toLowerCase())
        .toList();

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
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Granular Roles & Permissions (RBAC Matrix)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              DropdownButton<String>(
                value: roleNames.contains(selectedRole)
                    ? selectedRole
                    : roleNames.first,
                items: roleNames
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) onSelectRole(v);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (currentPerms.isEmpty)
            const Text('Loading role permission matrix...',
                style: TextStyle(color: AppColors.textSecondary))
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 16,
                columns: const [
                  DataColumn(label: Text('Module')),
                  DataColumn(label: Text('View')),
                  DataColumn(label: Text('Create')),
                  DataColumn(label: Text('Edit')),
                  DataColumn(label: Text('Approve')),
                  DataColumn(label: Text('Delete')),
                  DataColumn(label: Text('Branch-Scoped')),
                ],
                rows: currentPerms.map((perm) {
                  void update(RolePermissionModel next) {
                    final updatedList = currentPerms
                        .map((p) =>
                            p.moduleName == perm.moduleName ? next : p)
                        .toList();
                    ops.saveRolePermissions(selectedRole, perm.custom, updatedList);
                  }

                  return DataRow(cells: [
                    DataCell(Text(perm.moduleName,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Checkbox(
                      value: perm.canView,
                      onChanged: (v) =>
                          update(perm.copyWith(canView: v ?? false)),
                    )),
                    DataCell(Checkbox(
                      value: perm.canCreate,
                      onChanged: (v) =>
                          update(perm.copyWith(canCreate: v ?? false)),
                    )),
                    DataCell(Checkbox(
                      value: perm.canEdit,
                      onChanged: (v) =>
                          update(perm.copyWith(canEdit: v ?? false)),
                    )),
                    DataCell(Checkbox(
                      value: perm.canApprove,
                      onChanged: (v) =>
                          update(perm.copyWith(canApprove: v ?? false)),
                    )),
                    DataCell(Checkbox(
                      value: perm.canDelete,
                      onChanged: (v) =>
                          update(perm.copyWith(canDelete: v ?? false)),
                    )),
                    DataCell(Checkbox(
                      value: perm.branchScoped,
                      onChanged: (v) =>
                          update(perm.copyWith(branchScoped: v ?? true)),
                    )),
                  ]);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _BackupRecoveryCard extends StatelessWidget {
  const _BackupRecoveryCard();

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    final backups = ops.backups;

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
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'System Backups, Point-in-Time Restore & Retention (${backups.length})',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              CustomButton(
                label: 'Create Snapshot',
                icon: Icons.backup_rounded,
                onPressed: () async {
                  final b = await ops.createBackup();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(b != null
                          ? 'Created snapshot ${b.backupName} (${b.recordCount} records)'
                          : (ops.lastError ?? 'Snapshot failed')),
                      backgroundColor: b != null
                          ? AppColors.successGreen
                          : AppColors.dangerRed,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (backups.isEmpty)
            const Text('No backup snapshots recorded yet.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: backups.take(5).length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final b = backups[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.verified_user_outlined,
                      color: AppColors.primaryBlue),
                  title: Text('${b.backupName} (${b.backupType})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${b.recordCount} records • Retention: ${b.retentionDays}d • ${Formatters.relativeTime(b.createdAt)}',
                  ),
                  trailing: OutlinedButton(
                    onPressed: () async {
                      final ok = await ops.restoreBackup(b.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? 'Restored snapshot ${b.backupName}'
                              : (ops.lastError ?? 'Restore failed')),
                          backgroundColor: ok
                              ? AppColors.successGreen
                              : AppColors.dangerRed,
                        ),
                      );
                    },
                    child: const Text('Restore'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
