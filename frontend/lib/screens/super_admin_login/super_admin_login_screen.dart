import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';
import 'package:provider/provider.dart';

/// Screen 4A: Super Admin Login with demo credentials & password visibility toggle.
class SuperAdminLoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final VoidCallback onBack;

  const SuperAdminLoginScreen({
    super.key,
    required this.onLoginSuccess,
    required this.onBack,
  });

  @override
  State<SuperAdminLoginScreen> createState() => _SuperAdminLoginScreenState();
}

class _SuperAdminLoginScreenState extends State<SuperAdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _errorText = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final ok = await auth.loginSuperAdmin(
      username: _usernameController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;

    setState(() => _isLoading = false);
    if (!ok) {
      setState(() {
        _errorText = auth.lastError ??
            'Invalid credentials. Try demo username "${AppConstants.demoSuperAdminUsername}" and password "${AppConstants.demoSuperAdminPassword}".';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Signed in to Super Admin Dashboard'),
        backgroundColor: AppColors.successGreen,
      ),
    );
    widget.onLoginSuccess();
  }

  void _showForgotPasswordDialog() {
    final resetEmailController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Super Admin Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your registered admin email to simulate a password reset link, or use the local demo credentials below.',
              style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: resetEmailController,
              label: 'Admin Email',
              hint: 'admin@oms.com',
              prefixIcon: Icons.email_outlined,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Demo Credentials:\nUsername: ${AppConstants.demoSuperAdminUsername}\nPassword: ${AppConstants.demoSuperAdminPassword}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.darkBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailController.text.trim();
              final msg = await context
                  .read<AuthProvider>()
                  .requestPasswordReset(
                      email.isEmpty ? 'admin@oms.com' : email);
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(msg ?? 'Password reset instructions sent.'),
                  backgroundColor: AppColors.primaryBlue,
                ),
              );
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    ).whenComplete(resetEmailController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Super Admin Portal'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkBlue.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: OmsLogo(size: 46)),
                      const SizedBox(height: 22),
                      const Text(
                        'Super Admin Login',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in to oversee offices, user roles, and organization analytics.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      CustomTextField(
                        controller: _usernameController,
                        label: 'Username',
                        hint: 'Enter super admin username',
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            Validators.requiredField(v, 'Username'),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Enter password',
                        prefixIcon: Icons.lock_outline_rounded,
                        isPassword: true,
                        validator: Validators.password,
                        onFieldSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showForgotPasswordDialog,
                          child: const Text('Forgot Password?'),
                        ),
                      ),
                      if (_errorText != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: AppColors.lightRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.dangerRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      CustomButton(
                        label: 'Login',
                        icon: Icons.login_rounded,
                        expand: true,
                        isLoading: _isLoading,
                        onPressed: _login,
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.key_rounded,
                                size: 18, color: AppColors.primaryBlue),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Demo: ${AppConstants.demoSuperAdminUsername} / ${AppConstants.demoSuperAdminPassword}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkBlue,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _usernameController.text =
                                    AppConstants.demoSuperAdminUsername;
                                _passwordController.text =
                                    AppConstants.demoSuperAdminPassword;
                              },
                              child: const Text('Fill Demo'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
