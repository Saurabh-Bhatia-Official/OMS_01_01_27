import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';

/// Screen 3: Choose Login Type (Super Admin Login vs Normal Login).
class ChooseLoginScreen extends StatelessWidget {
  final VoidCallback onSelectSuperAdmin;
  final VoidCallback onSelectNormalLogin;
  final VoidCallback onBackToSetup;

  const ChooseLoginScreen({
    super.key,
    required this.onSelectSuperAdmin,
    required this.onSelectNormalLogin,
    required this.onBackToSetup,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Column(
                children: [
                  const OmsLogo(size: 50),
                  const SizedBox(height: 20),
                  const Text(
                    'Choose Login Type',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select the portal role that matches your access level.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final useRow = constraints.maxWidth >= 600;
                      final superAdminCard = _LoginRoleCard(
                        title: 'Super Admin Login',
                        subtitle:
                            'Manage all offices, global users, system reports, and platform settings.',
                        icon: Icons.admin_panel_settings_rounded,
                        tag: 'SYSTEM WIDE',
                        gradient: AppColors.primaryGradient,
                        isPrimary: true,
                        onTap: onSelectSuperAdmin,
                      );

                      final normalCard = _LoginRoleCard(
                        title: 'Normal Login',
                        subtitle:
                            'Select your assigned office or branch and manage employee records, shifts, and reports.',
                        icon: Icons.badge_rounded,
                        tag: 'OFFICE PORTAL',
                        isPrimary: false,
                        onTap: onSelectNormalLogin,
                      );

                      if (useRow) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: superAdminCard),
                              const SizedBox(width: 20),
                              Expanded(child: normalCard),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: [
                          superAdminCard,
                          const SizedBox(height: 16),
                          normalCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: onBackToSetup,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to Office Account Setup'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginRoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String tag;
  final Gradient? gradient;
  final bool isPrimary;
  final VoidCallback onTap;

  const _LoginRoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tag,
    required this.isPrimary,
    required this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isPrimary ? gradient : null,
        color: isPrimary ? null : AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: isPrimary ? null : Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkBlue.withValues(alpha: isPrimary ? 0.2 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? AppColors.white.withValues(alpha: 0.16)
                            : AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        icon,
                        size: 32,
                        color:
                            isPrimary ? AppColors.white : AppColors.primaryBlue,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? AppColors.white.withValues(alpha: 0.16)
                            : AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: isPrimary
                              ? AppColors.white
                              : AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: isPrimary ? AppColors.white : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: isPrimary
                        ? AppColors.lightBlue.withValues(alpha: 0.9)
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color:
                            isPrimary ? AppColors.white : AppColors.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color:
                          isPrimary ? AppColors.white : AppColors.primaryBlue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
