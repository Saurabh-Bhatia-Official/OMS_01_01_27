import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:oms_frontend/core/utils/formatters.dart';
import 'package:oms_frontend/core/utils/validators.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/custom_text_field.dart';
import 'package:provider/provider.dart';

/// Modal dialog for entering and verifying a 12-digit office activation code.
class EnterCodeDialog extends StatefulWidget {
  final VoidCallback onVerified;

  const EnterCodeDialog({super.key, required this.onVerified});

  @override
  State<EnterCodeDialog> createState() => _EnterCodeDialogState();
}

class _EnterCodeDialogState extends State<EnterCodeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final officeProvider = context.read<OfficeProvider>();
    final ok = officeProvider.verifyOfficeCode(_codeController.text);

    setState(() => _isLoading = false);
    if (!ok) {
      setState(() => _errorMessage = 'Invalid 12-digit code. Please verify.');
      return;
    }

    Navigator.of(context).pop();
    widget.onVerified();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.dialpad_rounded, color: AppColors.primaryBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Enter 12-Digit Office Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the 12-digit code provided by your organization administrator to link your workspace.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _codeController,
                label: '12-Digit Office Code',
                hint: 'e.g. 102488901234',
                prefixIcon: Icons.vpn_key_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                validator: Validators.twelveDigitCode,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 16, color: AppColors.primaryBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Demo Code: ${Formatters.formatTwelveDigitCode(AppConstants.demoOfficeCode)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.darkBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _codeController.text = AppConstants.demoOfficeCode;
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Use Demo'),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.dangerRed,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CustomButton(
          label: 'Verify & Continue',
          isLoading: _isLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
