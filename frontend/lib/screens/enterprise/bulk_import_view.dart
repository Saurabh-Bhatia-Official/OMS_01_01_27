import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 26: Bulk Data Import & Migration UI.
class BulkImportView extends StatefulWidget {
  final String? officeId;

  const BulkImportView({super.key, this.officeId});

  @override
  State<BulkImportView> createState() => _BulkImportViewState();
}

class _BulkImportViewState extends State<BulkImportView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String get _officeId =>
      widget.officeId ??
      context.read<OfficeProvider>().selectedOffice?.id ??
      'off-1';

  Future<void> _load() async {
    if (!mounted) return;
    await context.read<AnalyticsGovernanceProvider>().loadImports();
  }

  Future<void> _pickAndUploadCsv() async {
    final picked = await pickSingleFilePayload(isImage: false);
    if (picked == null || !mounted) return;
    final p = context.read<AnalyticsGovernanceProvider>();
    final ok = await p.uploadEmployeesCsv(
        picked.bytes, picked.name, _officeId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Import job processed (${picked.name})'
          : (p.lastError ?? 'Import failed')),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
    if (ok) _load();
  }

  Future<void> _uploadSampleTemplate() async {
    const csv =
        'employee_code,full_name,email,phone,department,designation\n'
        'EMP-9901,Asha Rao,asha.rao@oms.com,+919876543210,Engineering,Senior Developer\n';
    final p = context.read<AnalyticsGovernanceProvider>();
    final ok = await p.uploadEmployeesCsv(
        utf8.encode(csv), 'sample_employees.csv', _officeId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Sample employee CSV imported'
          : (p.lastError ?? 'Import failed')),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
    if (ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Bulk Data Import & Migration',
          subtitle:
              'CSV employee import with validation, duplicate detection & error logs',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Upload CSV File',
                icon: Icons.upload_file_outlined,
                onPressed: _pickAndUploadCsv,
              ),
              OutlinedButton(
                onPressed: _uploadSampleTemplate,
                child: const Text('Run Sample Import'),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.lastImportResult != null) ...[
                Text(
                  'Last Import: ${p.lastImportResult!['status'] ?? 'Done'} • Inserted: ${p.lastImportResult!['successCount'] ?? p.lastImportResult!['success_rows'] ?? 0}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue),
                ),
                const SizedBox(height: 12),
              ],
              if (p.importJobs.isEmpty)
                const Text('No bulk import jobs recorded yet.')
              else
                ...p.importJobs.map((j) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${j['file_name'] ?? j['id']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Type: ${j['import_type']} • Total: ${j['total_rows']} • Success: ${j['success_rows']} • Failed: ${j['failed_rows']}'),
                      trailing: StatusChip(label: '${j['status']}'),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}
