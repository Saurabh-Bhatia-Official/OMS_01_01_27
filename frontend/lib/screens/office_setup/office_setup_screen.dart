import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/responsive.dart';
import 'package:oms_frontend/screens/office_setup/create_office_dialog.dart';
import 'package:oms_frontend/screens/office_setup/enter_code_dialog.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';

/// Screen 1: Office Account Setup (Enter 12-Digit Code or Create Account).
class OfficeSetupScreen extends StatelessWidget {
  final VoidCallback onCodeVerified;
  final VoidCallback onAccountCreated;
  final VoidCallback onGoToLogin;

  const OfficeSetupScreen({
    super.key,
    required this.onCodeVerified,
    required this.onAccountCreated,
    required this.onGoToLogin,
  });

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline_rounded, color: AppColors.primaryBlue),
            SizedBox(width: 10),
            Text('OMS Setup Guide'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Connect to your OMS Spring Boot backend workspace using a 12-digit office code or create a new office.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              _helpTip(
                '12-Digit Office Code',
                'Use ${Formatters.formatTwelveDigitCode(AppConstants.demoOfficeCode)} or any 12-digit number.',
              ),
              const SizedBox(height: 10),
              _helpTip(
                'Super Admin Demo Login',
                'Username: ${AppConstants.demoSuperAdminUsername}  •  Password: ${AppConstants.demoSuperAdminPassword}',
              ),
              const SizedBox(height: 10),
              _helpTip(
                'Normal User Demo Login',
                'Username: ${AppConstants.demoNormalUsername}  •  Password: ${AppConstants.demoNormalPassword}',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _helpTip(String title, String detail) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.darkBlue,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Header branding banner
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(isMobile ? 24 : 34),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.darkBlue.withValues(alpha: 0.18),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const OmsLogo(size: 56, lightText: true),
                        const SizedBox(height: 18),
                        Text(
                          'Office Management System',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isMobile ? 24 : 30,
                            fontWeight: FontWeight.w800,
                            color: AppColors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Set up your organization workspace or connect an existing office using your 12-digit code.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            color: AppColors.lightBlue.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Two main setup action cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final useRow = constraints.maxWidth >= 620;
                      final enterCodeCard = _SetupActionCard(
                        icon: Icons.dialpad_rounded,
                        badge: 'EXISTING OFFICE',
                        title: 'Enter 12-Digit Code',
                        description:
                            'Link your device to a registered office using the 12-digit organization access code.',
                        buttonLabel: 'Enter Code',
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (_) => EnterCodeDialog(
                              onVerified: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Office code verified! Choose your login type.',
                                    ),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                                onCodeVerified();
                              },
                            ),
                          );
                        },
                      );

                      final createAccountCard = _SetupActionCard(
                        icon: Icons.add_business_rounded,
                        badge: 'NEW WORKSPACE',
                        title: 'Create Account',
                        description:
                            'Register a new office workspace, generate an access code, and set up your Super Admin.',
                        buttonLabel: 'Create Account',
                        isPrimary: true,
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (_) => CreateOfficeDialog(
                              onSuccess: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Office account registered successfully!',
                                    ),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                                onAccountCreated();
                              },
                            ),
                          );
                        },
                      );

                      if (useRow) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: enterCodeCard),
                              const SizedBox(width: 20),
                              Expanded(child: createAccountCard),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: [
                          enterCodeCard,
                          const SizedBox(height: 16),
                          createAccountCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Footer links: Need Help & Direct Login shortcut
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showHelpDialog(context),
                        icon: const Icon(Icons.help_outline_rounded, size: 18),
                        label: const Text('Need Help?'),
                      ),
                      const Text('•',
                          style: TextStyle(color: AppColors.textMuted)),
                      TextButton.icon(
                        onPressed: onGoToLogin,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Already Registered? Go to Login'),
                      ),
                    ],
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

class _SetupActionCard extends StatelessWidget {
  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final String buttonLabel;
  final bool isPrimary;
  final VoidCallback onTap;

  const _SetupActionCard({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPrimary ? AppColors.primaryBlue : AppColors.border,
          width: isPrimary ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkBlue.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isPrimary
                            ? AppColors.primaryBlue
                            : AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        icon,
                        size: 28,
                        color: isPrimary
                            ? AppColors.white
                            : AppColors.primaryBlue,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: isPrimary
                      ? ElevatedButton.icon(
                          onPressed: onTap,
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: Text(buttonLabel),
                        )
                      : OutlinedButton.icon(
                          onPressed: onTap,
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: Text(buttonLabel),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
