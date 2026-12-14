import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';

typedef OfficeSaveCallback = Future<void> Function(
  OfficeModel office, {
  Uint8List? logoBytes,
  String? logoFilename,
  bool removeLogo,
});

/// Modal form dialog for adding or editing an Office in Super Admin.
class OfficeFormDialog extends StatefulWidget {
  final OfficeModel? existingOffice;
  final OfficeSaveCallback onSave;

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

  Uint8List? _pickedLogoBytes;
  String? _pickedLogoName;
  bool _removeLogo = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingOffice != null;

  @override
  void initState() {
    super.initState();
    final o = widget.existingOffice;
    _nameController = TextEditingController(text: o?.name ?? '');
    _codeController = TextEditingController(
      text: o?.code ??
          '${DateTime.now().millisecondsSinceEpoch}'
              .padRight(12, '0')
              .substring(0, 12),
    );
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

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _pickedLogoBytes = file.bytes;
      _pickedLogoName = file.name;
      _removeLogo = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final o = widget.existingOffice;
    final result = OfficeModel(
      id: o?.id ?? '',
      name: _nameController.text.trim(),
      code: _codeController.text.trim(),
      location: _locationController.text.trim(),
      managerName: _managerController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      userCount: o?.userCount ?? 0,
      employeeCount: o?.employeeCount ?? 0,
      status: _status,
      type: _type,
      logoUrl: _removeLogo ? null : o?.logoUrl,
      logoPublicId: _removeLogo ? null : o?.logoPublicId,
      createdAt: o?.createdAt ?? DateTime.now(),
    );

    await widget.onSave(
      result,
      logoBytes: _pickedLogoBytes,
      logoFilename: _pickedLogoName,
      removeLogo: _removeLogo,
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingLogoUrl = _removeLogo ? null : widget.existingOffice?.logoUrl;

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
                // Office Logo (Cloudinary)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _pickedLogoBytes != null
                            ? Image.memory(
                                _pickedLogoBytes!,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                              )
                            : (existingLogoUrl != null && existingLogoUrl.isNotEmpty)
                                ? Image.network(
                                    existingLogoUrl,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _logoPlaceholder(),
                                  )
                                : _logoPlaceholder(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Office Logo (Cloudinary)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _pickedLogoName ??
                                  (existingLogoUrl != null
                                      ? 'Uploaded image'
                                      : 'PNG, JPG, WEBP up to 5MB'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _isSaving ? null : _pickLogo,
                        icon: const Icon(Icons.upload_rounded, size: 17),
                        label: Text(
                            existingLogoUrl != null || _pickedLogoBytes != null
                                ? 'Replace'
                                : 'Upload'),
                      ),
                      if (existingLogoUrl != null || _pickedLogoBytes != null)
                        IconButton(
                          tooltip: 'Remove logo',
                          onPressed: _isSaving
                              ? null
                              : () => setState(() {
                                    _pickedLogoBytes = null;
                                    _pickedLogoName = null;
                                    _removeLogo = true;
                                  }),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.dangerRed, size: 19),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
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
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CustomButton(
          label: _isEditing ? 'Save Changes' : 'Add Office',
          icon: _isEditing ? Icons.save_rounded : Icons.add_rounded,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _logoPlaceholder() {
    return Container(
      width: 52,
      height: 52,
      color: AppColors.lightBlue,
      child: const Icon(Icons.apartment_rounded, color: AppColors.primaryBlue),
    );
  }
}
