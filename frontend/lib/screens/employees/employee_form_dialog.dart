import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/employee_model.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:provider/provider.dart';

/// Modal form dialog for adding or editing an Employee record.
class EmployeeFormDialog extends StatefulWidget {
  final EmployeeModel? existingEmployee;
  final String officeId;
  final ValueChanged<EmployeeModel> onSave;

  const EmployeeFormDialog({
    super.key,
    this.existingEmployee,
    required this.officeId,
    required this.onSave,
  });

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _designationController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late String _department;
  late String _shift;
  late String _status;
  String? _reportingManagerId;
  String? _reportingManagerName;

  bool get _isEditing => widget.existingEmployee != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEmployee;
    _codeController = TextEditingController(
      text: e?.employeeCode ??
          'EMP-${(DateTime.now().millisecondsSinceEpoch % 9000) + 1000}',
    );
    _nameController = TextEditingController(text: e?.fullName ?? '');
    _designationController =
        TextEditingController(text: e?.designation ?? '');
    _emailController = TextEditingController(text: e?.email ?? '');
    _phoneController = TextEditingController(text: e?.phone ?? '');
    _department = e?.department ?? 'Operations';
    _shift = e?.shift ?? 'Morning (09:00 - 17:30)';
    _status = e?.status ?? 'Active';
    _reportingManagerId = e?.reportingManagerId;
    _reportingManagerName = e?.reportingManagerName;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _designationController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final e = widget.existingEmployee;
    final result = EmployeeModel(
      id: e?.id ?? 'emp-${DateTime.now().millisecondsSinceEpoch}',
      employeeCode: _codeController.text.trim(),
      fullName: _nameController.text.trim(),
      designation: _designationController.text.trim(),
      department: _department,
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      shift: _shift,
      status: _status,
      officeId: e?.officeId ?? widget.officeId,
      reportingManagerId: _reportingManagerId,
      reportingManagerName: _reportingManagerName,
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
            _isEditing ? Icons.edit_note_rounded : Icons.person_add_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isEditing ? 'Edit Employee Details' : 'Add Employee',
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
                  controller: _codeController,
                  label: 'Employee ID',
                  hint: 'EMP-1025',
                  prefixIcon: Icons.badge_outlined,
                  validator: (v) =>
                      Validators.requiredField(v, 'Employee ID'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'e.g. Arjun Deshmukh',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => Validators.requiredField(v, 'Full name'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _designationController,
                  label: 'Designation / Role',
                  hint: 'e.g. Senior Operations Lead',
                  prefixIcon: Icons.work_outline_rounded,
                  validator: (v) =>
                      Validators.requiredField(v, 'Designation'),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _emailController,
                  label: 'Work Email',
                  hint: 'employee@oms-enterprise.in',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: '+91 98201 11223',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _department,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Operations', child: Text('Operations')),
                    DropdownMenuItem(
                        value: 'Engineering', child: Text('Engineering')),
                    DropdownMenuItem(
                        value: 'Human Resources',
                        child: Text('Human Resources')),
                    DropdownMenuItem(value: 'Finance', child: Text('Finance')),
                    DropdownMenuItem(
                        value: 'Administration',
                        child: Text('Administration')),
                    DropdownMenuItem(
                        value: 'Client Relations',
                        child: Text('Client Relations')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _department = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _shift,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Shift'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Morning (09:00 - 17:30)',
                            child: Text('Morning (09:00 - 17:30)'),
                          ),
                          DropdownMenuItem(
                            value: 'General (10:00 - 18:30)',
                            child: Text('General (10:00 - 18:30)'),
                          ),
                          DropdownMenuItem(
                            value: 'Evening (14:00 - 22:30)',
                            child: Text('Evening (14:00 - 22:30)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _shift = v);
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
                              value: 'On Leave', child: Text('On Leave')),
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
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final candidates = context
                        .read<EmployeeProvider>()
                        .employees
                        .where((emp) => emp.id != widget.existingEmployee?.id)
                        .toList();
                    final validSelected = candidates.any(
                            (c) => c.id == _reportingManagerId)
                        ? _reportingManagerId
                        : '';
                    return DropdownButtonFormField<String>(
                      initialValue: validSelected,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Reporting Manager',
                        prefixIcon: Icon(Icons.supervisor_account_outlined),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: '',
                          child: Text('None (Top-Level)'),
                        ),
                        ...candidates.map((m) => DropdownMenuItem<String>(
                              value: m.id,
                              child: Text('${m.fullName} (${m.designation})'),
                            )),
                      ],
                      onChanged: (val) {
                        setState(() {
                          if (val == null || val.isEmpty) {
                            _reportingManagerId = null;
                            _reportingManagerName = null;
                          } else {
                            _reportingManagerId = val;
                            _reportingManagerName = candidates
                                .where((c) => c.id == val)
                                .firstOrNull
                                ?.fullName;
                          }
                        });
                      },
                    );
                  },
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
          label: _isEditing ? 'Save Changes' : 'Add Employee',
          icon: _isEditing ? Icons.save_rounded : Icons.add_rounded,
          onPressed: _submit,
        ),
      ],
    );
  }
}
