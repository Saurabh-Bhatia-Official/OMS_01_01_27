import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/models/module_record_model.dart';
import 'package:oms_frontend/providers/office_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:provider/provider.dart';

class AdvancedModulesScreen extends StatefulWidget {
  const AdvancedModulesScreen({super.key});

  @override
  State<AdvancedModulesScreen> createState() => _AdvancedModulesScreenState();
}

class _AdvancedModulesScreenState extends State<AdvancedModulesScreen> {
  static const Map<String, String> modules = {
    '01-dashboard': '01. Personal & Office Dashboard',
    '02-workspace': '02. Organization & Workspace Setup',
    '06-shifts': '06. Shift & Roster Management',
    '11-documents': '11. Basic Document Repository',
    '12-profile': '12. User Profile & Account Settings',
    '15-search-notifications': '15. In-App Notifications & Global Search',
    '16-rbac': '16. Granular Roles & Permissions',
    '17-attendance-security': '17. Geo-Fenced & Biometric Attendance',
    '18-hybrid-work': '18. Hybrid & Remote Work Management',
    '19-leave-policies': '19. Advanced Leave Policies & Accruals',
    '20-project-sprints': '20. Project & Sprint Workspace',
    '21-timesheets': '21. Timesheets & Work-Hour Logging',
    '22-onboarding': '22. Employee Onboarding & Offboarding',
    '23-appraisals': '23. Performance Appraisals & OKRs',
    '24-training': '24. Training & Compliance Learning',
    '25-payroll': '25. Payroll Processing & Salary Structures',
    '26-expenses': '26. Employee Expense & Reimbursement',
    '27-assets': '27. Office Asset & IT Inventory Tracking',
    '28-helpdesk': '28. Internal Helpdesk & IT Ticketing',
    '29-visitors': '29. Visitor & Front-Desk Management',
    '30-bookings': '30. Desk & Conference Room Booking',
    '31-stationery': '31. Office Stationery & Pantry Supplies',
    '32-maintenance': '32. Facility Maintenance & Vendor Logs',
    '33-e-signatures': '33. Document Versioning & E-Signatures',
    '34-approvals': '34. Multi-Level Approval Workflows',
    '35-engagement': '35. Employee Engagement & Pulse Surveys',
    '36-recruitment': '36. Recruitment & Applicant Tracking',
    '37-org-chart': '37. Org Chart & Hierarchy Visualizer',
    '38-travel': '38. Travel & Fleet Desk Management',
    '39-alerts': '39. Automated Multi-Channel Alerts',
    '40-analytics': '40. Advanced Workforce Analytics',
    '41-kpi': '41. Custom Executive KPI Dashboards',
    '42-import': '42. Bulk Data Import & Migration',
    '43-integrations': '43. REST API & Calendar Integrations',
    '44-audit': '44. Audit Trail & Compliance Centre',
    '45-sso': '45. Enterprise Security & SSO Controls',
    '46-backups': '46. System Backup, Recovery & Uptime SLA',
    '47-mobile': '47. Mobile App & Offline Check-In Sync',
    '48-capacity': '48. Shift & Workforce Capacity Forecasting',
    '49-billing': '49. Subscription, Licensing & Seat Billing',
    '50-governance': '50. Multi-Company & Group Governance',
  };

  String _selected = '18-hybrid-work';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    await context.read<OfficeOpsProvider>().loadModuleRecords(
          moduleKey: _selected,
          officeId: officeId,
        );
  }

  Future<void> _openEditor({ModuleRecordModel? existing}) async {
    final titleController =
        TextEditingController(text: existing?.title ?? '');
    final descriptionController =
        TextEditingController(text: existing?.description ?? '');
    final assigneeController =
        TextEditingController(text: existing?.assignee ?? '');
    String status = existing?.status ?? 'Open';
    String priority = existing?.priority ?? 'Medium';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Record' : 'Edit Record'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Description / notes',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: assigneeController,
                    decoration: const InputDecoration(
                      labelText: 'Assignee',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            'Open',
                            'In Progress',
                            'Pending Approval',
                            'Completed',
                            'Cancelled',
                          ].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                          onChanged: (value) =>
                              setDialogState(() => status = value ?? status),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: priority,
                          decoration:
                              const InputDecoration(labelText: 'Priority'),
                          items: const ['Low', 'Medium', 'High', 'Critical']
                              .map((value) => DropdownMenuItem(
                                  value: value, child: Text(value)))
                              .toList(),
                          onChanged: (value) => setDialogState(
                              () => priority = value ?? priority),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || titleController.text.trim().isEmpty) {
      titleController.dispose();
      descriptionController.dispose();
      assigneeController.dispose();
      return;
    }

    final officeId = context.read<OfficeProvider>().selectedOffice?.id;
    final record = ModuleRecordModel(
      id: existing?.id ?? '',
      moduleKey: _selected,
      moduleName: modules[_selected]!,
      title: titleController.text.trim(),
      description: descriptionController.text.trim(),
      status: status,
      priority: priority,
      officeId: officeId,
      assignee: assigneeController.text.trim(),
      owner: existing?.owner,
      metadata: existing?.metadata,
    );
    titleController.dispose();
    descriptionController.dispose();
    assigneeController.dispose();

    final ops = context.read<OfficeOpsProvider>();
    final ok = existing == null
        ? await ops.createModuleRecord(record) != null
        : await ops.updateModuleRecord(record);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Record saved' : (ops.lastError ?? 'Failed to save')),
        backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OfficeOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 430,
              child: DropdownButtonFormField<String>(
                value: _selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'OMS Module',
                  border: OutlineInputBorder(),
                ),
                items: modules.entries
                    .map((entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value,
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selected = value);
                  _load();
                },
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: const Text('Add Record'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (ops.isLoading)
          const LinearProgressIndicator()
        else if (ops.moduleRecords.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'No records yet. Add the first module record.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ops.moduleRecords.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final record = ops.moduleRecords[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(record.title,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                          if (record.description.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(record.description),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Chip(label: Text(record.status)),
                              Chip(label: Text(record.priority)),
                              if (record.assignee != null &&
                                  record.assignee!.isNotEmpty)
                                Chip(label: Text('Assignee: ${record.assignee}')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: () => _openEditor(existing: record),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: () async {
                        final ops = context.read<OfficeOpsProvider>();
                        await ops.deleteModuleRecord(record.id);
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.dangerRed),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
