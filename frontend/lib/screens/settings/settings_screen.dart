import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Shared Settings & Profile screen supporting Cloudinary avatar upload & DB-backed preferences.
class SettingsScreen extends StatelessWidget {
  final bool isSuperAdmin;
  final String? activeOfficeName;
  final VoidCallback? onSwitchOffice;

  const SettingsScreen({
    super.key,
    required this.isSuperAdmin,
    this.activeOfficeName,
    this.onSwitchOffice,
  });

  Future<void> _uploadAvatar(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty || !context.mounted) return;
    final file = result.files.first;
    if (file.bytes == null) return;

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.uploadMyAvatar(file.bytes!, file.name);
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Profile photo uploaded to Cloudinary'
            : (auth.errorMessage ?? 'Failed to upload photo')),
        backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  Future<void> _deleteAvatar(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.deleteMyAvatar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Profile photo removed'
            : (auth.errorMessage ?? 'Failed to remove photo')),
        backgroundColor: ok ? AppColors.primaryBlue : AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final avatarUrl = auth.currentUserAvatarUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Account summary card with Cloudinary Avatar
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
                radius: 30,
                backgroundColor: AppColors.primaryBlue,
                backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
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
              SizedBox(
                width: 320,
                child: Column(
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
                      isSuperAdmin
                          ? 'Super Administrator • ${auth.currentUserEmail}'
                          : 'Office Member (${activeOfficeName ?? 'Headquarters'}) • ${auth.currentUserEmail}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: auth.isLoading ? null : () => _uploadAvatar(context),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(avatarUrl != null && avatarUrl.isNotEmpty
                        ? 'Replace Photo'
                        : 'Upload Photo'),
                  ),
                  if (avatarUrl != null && avatarUrl.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed:
                          auth.isLoading ? null : () => _deleteAvatar(context),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.dangerRed),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Remove'),
                    ),
                  if (!isSuperAdmin && onSwitchOffice != null)
                    OutlinedButton.icon(
                      onPressed: onSwitchOffice,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Switch Office'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Preferences card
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
                  title: const Text('Automated Daily Snapshot'),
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

        // Live Backend Sync card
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
                      'Workspace Data Sync',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'All offices, users, employees, and media records are persisted in Neon PostgreSQL and Cloudinary.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              CustomButton(
                label: 'Refresh Data',
                icon: Icons.sync_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final officeProvider = context.read<OfficeProvider>();
                  final userProvider = context.read<UserProvider>();
                  final employeeProvider = context.read<EmployeeProvider>();
                  await officeProvider.fetchOffices();
                  if (isSuperAdmin) {
                    await officeProvider.loadSuperAdminDashboard();
                    await userProvider.fetchUsers();
                  } else {
                    await employeeProvider.fetchEmployees(
                        officeId: officeProvider.selectedOffice?.id);
                  }
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Workspace synchronized with backend'),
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
