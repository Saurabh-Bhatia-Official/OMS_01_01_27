import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 2: Hybrid & Remote Work Management UI.
class RemoteWorkView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const RemoteWorkView({super.key, required this.isAdmin, this.officeId});

  @override
  State<RemoteWorkView> createState() => _RemoteWorkViewState();
}

class _RemoteWorkViewState extends State<RemoteWorkView> {
  String _statusFilter = 'All';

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
    await context
        .read<WorkforceHrProvider>()
        .loadRemoteWork(officeId: widget.officeId, all: widget.isAdmin);
  }

  void _openCreatePolicyDialog() {
    final nameCtrl = TextEditingController();
    final maxDaysCtrl = TextEditingController(text: '2');
    final coreDaysCtrl = TextEditingController(text: 'TUE,WED');
    String defaultMode = 'HYBRID';
    bool requiresApproval = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Work Mode Policy'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Policy Name'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: defaultMode,
                  decoration: const InputDecoration(labelText: 'Default Mode'),
                  items: const [
                    DropdownMenuItem(value: 'HYBRID', child: Text('HYBRID')),
                    DropdownMenuItem(value: 'REMOTE', child: Text('REMOTE')),
                    DropdownMenuItem(value: 'ONSITE', child: Text('ONSITE')),
                  ],
                  onChanged: (v) => setS(() => defaultMode = v ?? 'HYBRID'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: maxDaysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Max Remote Days / Week'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: coreDaysCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Core Office Days (e.g. TUE,WED)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Requires Manager Approval'),
                  value: requiresApproval,
                  onChanged: (v) => setS(() => requiresApproval = v),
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
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createWorkModePolicy({
                  'officeId': _officeId,
                  'name': nameCtrl.text.trim(),
                  'defaultMode': defaultMode,
                  'maxRemoteDaysPerWeek': int.tryParse(maxDaysCtrl.text) ?? 2,
                  'requiresApproval': requiresApproval,
                  'coreOfficeDays': coreDaysCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _showResult(ok, p.lastError ?? 'Work mode policy created');
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openRequestDialog() {
    final now = DateTime.now();
    final startCtrl = TextEditingController(
        text: now.toIso8601String().substring(0, 10));
    final endCtrl = TextEditingController(
        text: now.add(const Duration(days: 1)).toIso8601String().substring(0, 10));
    final reasonCtrl = TextEditingController();
    String mode = 'REMOTE';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Request Hybrid / Remote Work'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: mode,
                  decoration: const InputDecoration(labelText: 'Work Mode'),
                  items: const [
                    DropdownMenuItem(value: 'REMOTE', child: Text('Remote (WFH)')),
                    DropdownMenuItem(value: 'HYBRID', child: Text('Hybrid')),
                  ],
                  onChanged: (v) => setS(() => mode = v ?? 'REMOTE'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: startCtrl,
                  decoration: const InputDecoration(labelText: 'Start Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: endCtrl,
                  decoration: const InputDecoration(labelText: 'End Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Reason'),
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
                if (reasonCtrl.text.trim().isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.submitRemoteRequest({
                  'officeId': _officeId,
                  'workMode': mode,
                  'startDate': startCtrl.text.trim(),
                  'endDate': endCtrl.text.trim(),
                  'reason': reasonCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _showResult(ok, p.lastError ?? 'Remote work request submitted');
                if (ok) _load();
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showResult(bool ok, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
    final filtered = p.remoteWorkRequests.where((r) {
      if (_statusFilter == 'All') return true;
      return '${r['status']}'.toLowerCase() == _statusFilter.toLowerCase();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (p.lastError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(p.lastError!,
                style: const TextStyle(color: AppColors.dangerRed)),
          ),
        EnterpriseCard(
          title: 'Work Mode Policies',
          subtitle: 'Hybrid schedules, core office days & remote limits',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Request WFH / Hybrid',
                icon: Icons.home_work_outlined,
                onPressed: _openRequestDialog,
              ),
              if (widget.isAdmin)
                CustomButton(
                  label: 'New Policy',
                  icon: Icons.add,
                  onPressed: _openCreatePolicyDialog,
                ),
            ],
          ),
          child: p.workModePolicies.isEmpty
              ? const Text('No work mode policies configured yet.')
              : Column(
                  children: p.workModePolicies
                      .map((pol) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.policy_outlined,
                                color: AppColors.primaryBlue),
                            title: Text('${pol['name']} (${pol['defaultMode'] ?? pol['default_mode']})',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Max ${pol['maxRemoteDaysPerWeek'] ?? pol['max_remote_days_per_week']} remote days/wk • Core: ${pol['coreOfficeDays'] ?? pol['core_office_days'] ?? '-'}'),
                            trailing: StatusChip(
                              label: (pol['requiresApproval'] ?? pol['requires_approval']) == true
                                  ? 'APPROVAL REQ'
                                  : 'AUTO',
                            ),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Remote & Hybrid Work Requests',
          subtitle: 'Approval queue and work location schedule',
          trailing: DropdownButton<String>(
            value: _statusFilter,
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All')),
              DropdownMenuItem(value: 'Pending', child: Text('Pending')),
              DropdownMenuItem(value: 'Approved', child: Text('Approved')),
              DropdownMenuItem(value: 'Rejected', child: Text('Rejected')),
            ],
            onChanged: (v) => setState(() => _statusFilter = v ?? 'All'),
          ),
          child: filtered.isEmpty
              ? const Text('No remote work requests found.')
              : Column(
                  children: filtered.map((req) {
                    final id = '${req['id']}';
                    final status = '${req['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${req['username'] ?? req['user_id']} • ${req['workMode'] ?? req['work_mode']} (${req['startDate'] ?? req['start_date']} to ${req['endDate'] ?? req['end_date']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${req['reason'] ?? ''}'),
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
                                final ok = await p.reviewRemoteRequest(
                                    id, 'Approved', 'Approved via OMS');
                                if (ok) _load();
                              },
                            ),
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.cancel_outlined,
                                  color: AppColors.dangerRed),
                              onPressed: () async {
                                final ok = await p.reviewRemoteRequest(
                                    id, 'Rejected', 'Rejected via OMS');
                                if (ok) _load();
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
