import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/user_model.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:provider/provider.dart';

/// Modal form dialog for adding or editing a User in Super Admin.
class UserFormDialog extends StatefulWidget {
  final UserModel? existingUser;
  final ValueChanged<UserModel> onSave;

  const UserFormDialog({
    super.key,
    this.existingUser,
    required this.onSave,
  });

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late String _role;
  late String _officeName;
  late String _status;

  bool get _isEditing => widget.existingUser != null;

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _nameController = TextEditingController(text: u?.fullName ?? '');
    _usernameController = TextEditingController(text: u?.username ?? '');
    _emailController = TextEditingController(text: u?.email ?? '');
    _passwordController = TextEditingController();
    _role = u?.role ?? 'Staff';
    _officeName = u?.officeName ?? 'Headquarters (India)';
    _status = u?.status ?? 'Active';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final u = widget.existingUser;
    final offices = context.read<OfficeProvider>().offices;
    final matchedOffice =
        offices.where((o) => o.name == _officeName).firstOrNull;
    final result = UserModel(
      id: u?.id ?? 'usr-${DateTime.now().millisecondsSinceEpoch}',
      fullName: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      role: _role,
      officeId: matchedOffice?.id ?? u?.officeId,
      officeName: _officeName,
      status: _status,
      lastLogin: u?.lastLogin ?? DateTime.now(),
    );
    Navigator.of(context).pop();
    widget.onSave(result);
  }

  @override
  Widget build(BuildContext context) {
    final officeNames = context
        .read<OfficeProvider>()
        .offices
        .map((o) => o.name)
        .toSet()
        .toList();
    if (!officeNames.contains(_officeName)) {
      officeNames.insert(0, _officeName);
    }

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            _isEditing ? Icons.manage_accounts_rounded : Icons.person_add_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isEditing ? 'Edit User' : 'Add New User',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
              children: [
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'e.g. Priya Nair',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => Validators.requiredField(v, 'Full name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _usernameController,
                  label: 'Username',
                  hint: 'e.g. priya.nair',
                  prefixIcon: Icons.alternate_email_rounded,
                  validator: (v) => Validators.requiredField(v, 'Username'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hint: 'priya@oms-enterprise.in',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _officeName,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Assigned Office'),
                  items: officeNames
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _officeName = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _role,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Super Admin', child: Text('Super Admin')),
                          DropdownMenuItem(
                              value: 'Office Admin',
                              child: Text('Office Admin')),
                          DropdownMenuItem(
                              value: 'Manager', child: Text('Manager')),
                          DropdownMenuItem(
                              value: 'Staff', child: Text('Staff')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _role = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Active', child: Text('Active')),
                          DropdownMenuItem(
                              value: 'Suspended', child: Text('Suspended')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CustomButton(
          label: _isEditing ? 'Save Changes' : 'Add User',
          icon: _isEditing ? Icons.save_rounded : Icons.person_add_alt_1_rounded,
          onPressed: _submit,
        ),
      ],
    );
  }
}
