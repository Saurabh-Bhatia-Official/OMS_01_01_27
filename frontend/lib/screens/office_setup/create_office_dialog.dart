import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:provider/provider.dart';

/// Registration dialog to create a new Office Account from Screen 1.
class CreateOfficeDialog extends StatefulWidget {
  final VoidCallback onSuccess;

  const CreateOfficeDialog({super.key, required this.onSuccess});

  @override
  State<CreateOfficeDialog> createState() => _CreateOfficeDialogState();
}

class _CreateOfficeDialogState extends State<CreateOfficeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _officeNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _managerController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  String _officeType = 'Headquarters';
  bool _agreeTerms = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _officeNameController.dispose();
    _locationController.dispose();
    _managerController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the workspace terms to continue.'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final officeProvider = context.read<OfficeProvider>();
    final authProvider = context.read<AuthProvider>();

    final created = await officeProvider.createOfficeFromSetup(
      name: _officeNameController.text,
      location: _locationController.text,
      managerName: _managerController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      type: _officeType,
    );
    if (!mounted) return;

    setState(() => _isLoading = false);
    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            officeProvider.lastError ?? 'Failed to create office account.',
          ),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    authProvider.setPendingCreatedOffice(created);
    Navigator.of(context).pop();
    widget.onSuccess();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.add_business_rounded, color: AppColors.primaryBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Create Office Account',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Register a new organization or branch workspace. A 12-digit office code will be generated automatically.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _officeNameController,
                  label: 'Office / Organization Name',
                  hint: 'e.g. Apex Global Headquarters',
                  prefixIcon: Icons.apartment_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, 'Office name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _locationController,
                  label: 'City & Region',
                  hint: 'e.g. Bengaluru, India',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) =>
                      Validators.requiredField(v, 'City & region'),
                ),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Office Type',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _officeType,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.category_outlined,
                            color: AppColors.textSecondary, size: 20),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Headquarters', child: Text('Headquarters')),
                        DropdownMenuItem(
                            value: 'Branch', child: Text('Branch Office')),
                        DropdownMenuItem(
                            value: 'Regional', child: Text('Regional Office')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _officeType = value);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _managerController,
                  label: 'Primary Contact / Administrator',
                  hint: 'e.g. Rajesh Kumar',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, 'Administrator name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _emailController,
                  label: 'Official Email',
                  hint: 'admin@company.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Contact Phone',
                  hint: '+91 98765 43210',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _agreeTerms,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.primaryBlue,
                  title: const Text(
                    'Confirm local demo workspace configuration',
                    style: TextStyle(fontSize: 13),
                  ),
                  onChanged: (v) => setState(() => _agreeTerms = v ?? false),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CustomButton(
          label: 'Create Office Account',
          icon: Icons.check_rounded,
          isLoading: _isLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
