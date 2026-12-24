import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 18: Multi-Level Approval Workflows UI.
class ApprovalsWorkflowView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const ApprovalsWorkflowView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<ApprovalsWorkflowView> createState() => _ApprovalsWorkflowViewState();
}

class _ApprovalsWorkflowViewState extends State<ApprovalsWorkflowView> {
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
    await context.read<AnalyticsGovernanceProvider>().loadApprovals();
  }

  void _openCreateWorkflowDialog() {
    final nameCtrl = TextEditingController();
    String moduleName = 'EXPENSES';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Multi-Level Approval Workflow'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Workflow Name')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: moduleName,
                  decoration: const InputDecoration(labelText: 'Target Module'),
                  items: const [
                    DropdownMenuItem(value: 'EXPENSES', child: Text('Expenses')),
                    DropdownMenuItem(value: 'LEAVES', child: Text('Leaves')),
                    DropdownMenuItem(value: 'TRAVEL', child: Text('Travel')),
                    DropdownMenuItem(value: 'DOCUMENTS', child: Text('Documents')),
                  ],
                  onChanged: (v) => setS(() => moduleName = v ?? 'EXPENSES'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final p = context.read<AnalyticsGovernanceProvider>();
                final ok = await p.createApprovalWorkflow({
                  'officeId': _officeId,
                  'name': nameCtrl.text.trim(),
                  'moduleName': moduleName,
                  'steps': [
                    {'stepOrder': 1, 'role': 'MANAGER', 'mode': 'SEQUENTIAL'},
                    {
                      'stepOrder': 2,
                      'role': 'OFFICE_ADMIN',
                      'mode': 'SEQUENTIAL'
                    },
                  ],
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content:
                      Text(ok ? 'Workflow created' : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Configurable Approval Workflows',
          subtitle: 'Sequential & parallel multi-level approval chains',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'New Workflow',
                  icon: Icons.account_tree_outlined,
                  onPressed: _openCreateWorkflowDialog,
                )
              : null,
          child: p.approvalWorkflows.isEmpty
              ? const Text('No approval workflows configured.')
              : Column(
                  children: p.approvalWorkflows
                      .map((wf) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${wf['name']} (${wf['module_name'] ?? wf['moduleName']})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text('ID: ${wf['id']}'),
                            trailing: OutlinedButton(
                              onPressed: () async {
                                final ok = await p.startApprovalInstance({
                                  'workflowId': '${wf['id']}',
                                  'officeId': _officeId,
                                  'referenceId':
                                      'REF-${DateTime.now().millisecondsSinceEpoch % 10000}',
                                  'summary': 'Approval request for ${wf['name']}',
                                });
                                if (ok) _load();
                              },
                              child: const Text('Start Request'),
                            ),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Approval Instances & Queue',
          subtitle: 'Pending approvals, delegation & decision history',
          child: p.approvalInstances.isEmpty
              ? const Text('No active approval instances.')
              : Column(
                  children: p.approvalInstances.map((inst) {
                    final id = '${inst['id']}';
                    final status = '${inst['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${inst['reference_id']} • ${inst['summary'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Level ${inst['current_step'] ?? 1} • Requested by: ${inst['requested_by'] ?? '-'}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (widget.isAdmin && status == 'Pending') ...[
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check_circle_outline,
                                  color: AppColors.successGreen),
                              onPressed: () async {
                                if (await p.actOnApproval(
                                    id, 'Approved', 'Approved')) {
                                  _load();
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.cancel_outlined,
                                  color: AppColors.dangerRed),
                              onPressed: () async {
                                if (await p.actOnApproval(
                                    id, 'Rejected', 'Rejected')) {
                                  _load();
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
