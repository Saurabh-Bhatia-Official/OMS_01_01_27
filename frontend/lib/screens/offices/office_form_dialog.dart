import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';

/// Modal form dialog for adding or editing an Office in Super Admin.
class OfficeFormDialog extends StatefulWidget {
  final OfficeModel? existingOffice;
  final ValueChanged<OfficeModel> onSave;

  const OfficeFormDialog({
    super.key,
    this.existingOffice,
    required this.onSave,
  });

  @override
  State<OfficeFormDialog> createState() => _OfficeFormDialogState();
}

class _OfficeFormDialogState extends State<OfficeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _locationController;
  late final TextEditingController _managerController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late String _status;
  late String _type;

  bool get _isEditing => widget.existingOffice != null;

  @override
  void initState() {
    super.initState();
    final o = widget.existingOffice;
    _nameController = TextEditingController(text: o?.name ?? '');
    _codeController = TextEditingController(
        text: o?.code ??
            '${DateTime.now().millisecondsSinceEpoch}'.padRight(12, '0').substring(0, 12));
    _locationController = TextEditingController(text: o?.location ?? '');
    _managerController = TextEditingController(text: o?.managerName ?? '');
    _emailController = TextEditingController(text: o?.email ?? '');
    _phoneController = TextEditingController(text: o?.phone ?? '');
    _status = o?.status ?? 'Active';
    _type = o?.type ?? 'Branch';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _locationController.dispose();
    _managerController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final o = widget.existingOffice;
    final result = OfficeModel(
      id: o?.id ?? 'off-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      code: _codeController.text.trim(),
      location: _locationController.text.trim(),
      managerName: _managerController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      userCount: o?.userCount ?? 8,
      employeeCount: o?.employeeCount ?? 45,
      status: _status,
      type: _type,
      createdAt: o?.createdAt ?? DateTime.now(),
    );
    Navigator.of(context).pop();
    widget.onSave(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            _isEditing ? Icons.edit_location_alt_rounded : Icons.add_business_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isEditing ? 'Edit Office' : 'Add New Office',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: _nameController,
                  label: 'Office Name',
                  hint: 'e.g. Bengaluru South Hub',
                  prefixIcon: Icons.apartment_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, 'Office name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _codeController,
                  label: '12-Digit Office Code',
                  hint: '12 numeric digits',
                  prefixIcon: Icons.vpn_key_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  validator: Validators.twelveDigitCode,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _locationController,
                  label: 'Location',
                  hint: 'City, State',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) => Validators.requiredField(v, 'Location'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _managerController,
                  label: 'Office Manager',
                  hint: 'Full name',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, 'Manager name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _emailController,
                  label: 'Contact Email',
                  hint: 'office@oms-enterprise.in',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Contact Phone',
                  hint: '+91 80 4421 8900',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _type,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Headquarters',
                              child: Text('Headquarters')),
                          DropdownMenuItem(
                              value: 'Branch', child: Text('Branch')),
                          DropdownMenuItem(
                              value: 'Regional', child: Text('Regional')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _type = v);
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
                              value: 'Inactive', child: Text('Inactive')),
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
          label: _isEditing ? 'Save Changes' : 'Add Office',
          icon: _isEditing ? Icons.save_rounded : Icons.add_rounded,
          onPressed: _submit,
        ),
      ],
    );
  }
}
