import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/user_model.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/user_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';
import 'package:provider/provider.dart';

/// Super Admin Account Creation screen reached from Screen 2.
class CreateSuperAdminScreen extends StatefulWidget {
  final VoidCallback onAccountReady;

  const CreateSuperAdminScreen({super.key, required this.onAccountReady});

  @override
  State<CreateSuperAdminScreen> createState() => _CreateSuperAdminScreenState();
}

class _CreateSuperAdminScreenState extends State<CreateSuperAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final userProvider = context.read<UserProvider>();
    final officeProvider = context.read<OfficeProvider>();

    final officeName =
        authProvider.pendingCreatedOffice?.name ?? 'Headquarters (India)';

    authProvider.registerSuperAdmin(
      fullName: _fullNameController.text,
      username: _usernameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    userProvider.addUser(
      UserModel(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        fullName: _fullNameController.text.trim(),
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        role: 'Super Admin',
        officeName: officeName,
        status: 'Active',
        lastLogin: DateTime.now(),
      ),
    );

    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Super Admin "${_usernameController.text.trim()}" created! Choose how to log in.',
        ),
        backgroundColor: AppColors.successGreen,
      ),
    );
    officeProvider.selectOffice(authProvider.pendingCreatedOffice);
    widget.onAccountReady();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Super Admin Setup'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkBlue.withValues(alpha: 0.07),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: OmsLogo(size: 42)),
                      const SizedBox(height: 20),
                      const Text(
                        'Create Super Admin Account',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Set up primary administrator credentials for full organizational control.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      CustomTextField(
                        controller: _fullNameController,
                        label: 'Full Name',
                        hint: 'e.g. Aarav Sharma',
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            Validators.requiredField(v, 'Full name'),
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _usernameController,
                        label: 'Username',
                        hint: 'e.g. aarav.admin',
                        prefixIcon: Icons.alternate_email_rounded,
                        validator: (v) =>
                            Validators.requiredField(v, 'Username'),
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _emailController,
                        label: 'Admin Email',
                        hint: 'admin@oms-enterprise.in',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Minimum 6 characters',
                        prefixIcon: Icons.lock_outline_rounded,
                        isPassword: true,
                        validator: Validators.password,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: _confirmController,
                        label: 'Confirm Password',
                        hint: 'Re-enter password',
                        prefixIcon: Icons.lock_reset_rounded,
                        isPassword: true,
                        validator: (v) => Validators.confirmPassword(
                            v, _passwordController.text),
                      ),
                      const SizedBox(height: 24),
                      CustomButton(
                        label: 'Save Super Admin & Continue',
                        icon: Icons.verified_user_rounded,
                        expand: true,
                        isLoading: _isLoading,
                        onPressed: _submit,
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
