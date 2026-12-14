import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/models/office_model.dart';
import 'package:oms_frontend/providers/auth_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:oms_frontend/widgets/office_card.dart';
import 'package:oms_frontend/widgets/oms_logo.dart';
import 'package:provider/provider.dart';

/// Screen 6B: Office/Project Selection after Normal Login.
class OfficeSelectionScreen extends StatefulWidget {
  final VoidCallback onContinue;
  final VoidCallback onBack;

  const OfficeSelectionScreen({
    super.key,
    required this.onContinue,
    required this.onBack,
  });

  @override
  State<OfficeSelectionScreen> createState() => _OfficeSelectionScreenState();
}

class _OfficeSelectionScreenState extends State<OfficeSelectionScreen> {
  OfficeModel? _selected;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selected = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OfficeProvider>().fetchSelectableOffices();
      }
    });
  }

  void _handleContinue() {
    if (_selected == null) {
      setState(() {
        _validationError = 'Please select an office or project to continue.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an office to continue'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    context.read<OfficeProvider>().selectOffice(_selected);
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final officeProvider = context.watch<OfficeProvider>();
    final selectableOffices = officeProvider.selectableOffices;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Select Office'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const OmsLogo(size: 40, showText: false),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${auth.currentUserName}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Text(
                              'Select your assigned office or project to open its dashboard.',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (officeProvider.isLoading && selectableOffices.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (officeProvider.errorMessage != null &&
                      selectableOffices.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.lightRed,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppColors.dangerRed),
                          const SizedBox(width: 10),
                          Expanded(child: Text(officeProvider.errorMessage!)),
                          TextButton(
                            onPressed: () =>
                                officeProvider.fetchSelectableOffices(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: selectableOffices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final office = selectableOffices[index];
                        return OfficeCard(
                          office: office,
                          isSelected: _selected?.id == office.id,
                          onTap: () {
                            setState(() {
                              _selected = office;
                              _validationError = null;
                            });
                          },
                        );
                      },
                    ),
                  if (_validationError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.lightRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              size: 18, color: AppColors.dangerRed),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _validationError!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.dangerRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  CustomButton(
                    label: _selected != null
                        ? 'Continue to ${_selected!.name}'
                        : 'Continue',
                    icon: Icons.arrow_forward_rounded,
                    expand: true,
                    onPressed: _handleContinue,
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
