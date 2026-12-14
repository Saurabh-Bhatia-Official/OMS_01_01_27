import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';
import 'package:provider/provider.dart';

/// Screen 2: Office Account Created confirmation screen.
class AccountCreatedScreen extends StatelessWidget {
  final VoidCallback onCreateSuperAdmin;
  final VoidCallback onSkipToLogin;

  const AccountCreatedScreen({
    super.key,
    required this.onCreateSuperAdmin,
    required this.onSkipToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final office = context.watch<AuthProvider>().pendingCreatedOffice;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkBlue.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const OmsLogo(size: 40),
                    const SizedBox(height: 28),
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.successGreen.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.successGreen,
                        size: 54,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Office Account Created Successfully!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your office workspace has been provisioned in the database. Next, create a Super Admin account to manage branches, users, and reports.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (office != null) ...[
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              office.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkBlue,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${office.location} • ${office.type}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '12-Digit Code: ${Formatters.formatTwelveDigitCode(office.code)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryBlue,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    CustomButton(
                      label: 'Create Super Admin Account',
                      icon: Icons.admin_panel_settings_rounded,
                      expand: true,
                      onPressed: onCreateSuperAdmin,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: onSkipToLogin,
                      child: const Text('Proceed to Login Selection'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
