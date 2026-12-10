import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Shared Settings screen supporting local SharedPreferences toggles & mock reset.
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Account summary card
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
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryBlue,
                child: Text(
                  auth.currentUserName.isNotEmpty
                      ? auth.currentUserName[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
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
              if (!isSuperAdmin && onSwitchOffice != null)
                OutlinedButton.icon(
                  onPressed: onSwitchOffice,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Switch Office'),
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
                      'Keep local demo configuration synced via SharedPreferences'),
                  value: auth.autoBackup,
                  onChanged: (v) => auth.updatePreference(autoBackup: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Demo Data management card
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
                      'Reset Demo Data',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Restore the original 12 offices, 245 users, and 3,250 employees sample dataset.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              CustomButton(
                label: 'Reset Data',
                icon: Icons.restart_alt_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Reset Demo Dataset',
                    message:
                        'Restore all offices, users, and employee records back to initial mock values?',
                    confirmLabel: 'Reset',
                    isDestructive: false,
                  );
                  if (!ok || !context.mounted) return;

                  context.read<OfficeProvider>().resetMockData();
                  context.read<UserProvider>().resetMockData();
                  context.read<EmployeeProvider>().resetMockData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Demo dataset restored to initial values'),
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
