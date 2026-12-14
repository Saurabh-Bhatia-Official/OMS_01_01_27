import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/employee_model.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';

typedef EmployeeSaveCallback = Future<void> Function(
  EmployeeModel employee, {
  Uint8List? photoBytes,
  String? photoFilename,
  bool removePhoto,
  Uint8List? docBytes,
  String? docFilename,
  bool removeDoc,
});

/// Modal form dialog for adding or editing an Employee record with photo & document upload.
class EmployeeFormDialog extends StatefulWidget {
  final EmployeeModel? existingEmployee;
  final String officeId;
  final EmployeeSaveCallback onSave;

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

  Uint8List? _pickedPhotoBytes;
  String? _pickedPhotoName;
  bool _removePhoto = false;

  Uint8List? _pickedDocBytes;
  String? _pickedDocName;
  bool _removeDoc = false;

  bool _isSaving = false;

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

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _pickedPhotoBytes = file.bytes;
      _pickedPhotoName = file.name;
      _removePhoto = false;
    });
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'csv'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _pickedDocBytes = file.bytes;
      _pickedDocName = file.name;
      _removeDoc = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final e = widget.existingEmployee;
    final result = EmployeeModel(
      id: e?.id ?? '',
      employeeCode: _codeController.text.trim(),
      fullName: _nameController.text.trim(),
      designation: _designationController.text.trim(),
      department: _department,
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      shift: _shift,
      status: _status,
      officeId: e?.officeId ?? widget.officeId,
      photoUrl: _removePhoto ? null : e?.photoUrl,
      photoPublicId: _removePhoto ? null : e?.photoPublicId,
      documentUrl: _removeDoc ? null : e?.documentUrl,
      documentPublicId: _removeDoc ? null : e?.documentPublicId,
      documentName: _removeDoc ? null : e?.documentName,
    );

    await widget.onSave(
      result,
      photoBytes: _pickedPhotoBytes,
      photoFilename: _pickedPhotoName,
      removePhoto: _removePhoto,
      docBytes: _pickedDocBytes,
      docFilename: _pickedDocName,
      removeDoc: _removeDoc,
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingPhotoUrl =
        _removePhoto ? null : widget.existingEmployee?.photoUrl;
    final existingDocName =
        _removeDoc ? null : widget.existingEmployee?.documentName;
    final existingDocUrl =
        _removeDoc ? null : widget.existingEmployee?.documentUrl;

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
                // Photo upload
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.lightBlue,
                        backgroundImage: _pickedPhotoBytes != null
                            ? MemoryImage(_pickedPhotoBytes!)
                            : (existingPhotoUrl != null &&
                                    existingPhotoUrl.isNotEmpty)
                                ? NetworkImage(existingPhotoUrl)
                                    as ImageProvider
                                : null,
                        child: (_pickedPhotoBytes == null &&
                                (existingPhotoUrl == null ||
                                    existingPhotoUrl.isEmpty))
                            ? const Icon(Icons.badge_outlined,
                                color: AppColors.primaryBlue)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Employee Photo (Cloudinary)',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              _pickedPhotoName ??
                                  (existingPhotoUrl != null
                                      ? 'Uploaded photo'
                                      : 'JPG, PNG, WEBP up to 5MB'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _isSaving ? null : _pickPhoto,
                        icon: const Icon(Icons.upload_rounded, size: 16),
                        label: Text(existingPhotoUrl != null ||
                                _pickedPhotoBytes != null
                            ? 'Replace'
                            : 'Upload'),
                      ),
                      if (existingPhotoUrl != null || _pickedPhotoBytes != null)
                        IconButton(
                          tooltip: 'Remove photo',
                          onPressed: _isSaving
                              ? null
                              : () => setState(() {
                                    _pickedPhotoBytes = null;
                                    _pickedPhotoName = null;
                                    _removePhoto = true;
                                  }),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.dangerRed, size: 18),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Document upload
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined,
                          color: AppColors.primaryBlue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ID / Resume Document (Cloudinary)',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              _pickedDocName ??
                                  existingDocName ??
                                  (existingDocUrl != null
                                      ? 'Uploaded document'
                                      : 'PDF, DOC, DOCX, TXT up to 10MB'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _isSaving ? null : _pickDocument,
                        icon: const Icon(Icons.attach_file_rounded, size: 16),
                        label: Text(existingDocUrl != null ||
                                _pickedDocBytes != null
                            ? 'Replace'
                            : 'Attach'),
                      ),
                      if (existingDocUrl != null || _pickedDocBytes != null)
                        IconButton(
                          tooltip: 'Remove document',
                          onPressed: _isSaving
                              ? null
                              : () => setState(() {
                                    _pickedDocBytes = null;
                                    _pickedDocName = null;
                                    _removeDoc = true;
                                  }),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.dangerRed, size: 18),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CustomButton(
          label: _isEditing ? 'Save Changes' : 'Add Employee',
          icon: _isEditing ? Icons.save_rounded : Icons.add_rounded,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
      ],
    );
  }
}
