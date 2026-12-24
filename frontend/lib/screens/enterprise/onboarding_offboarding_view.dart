import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 6: Employee Onboarding & Offboarding UI.
class OnboardingOffboardingView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const OnboardingOffboardingView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<OnboardingOffboardingView> createState() =>
      _OnboardingOffboardingViewState();
}

class _OnboardingOffboardingViewState extends State<OnboardingOffboardingView> {
  String? _selectedWorkflowId;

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
    final p = context.read<WorkforceHrProvider>();
    await Future.wait([
      p.loadOnboardingOffboarding(
          officeId: widget.officeId, isAdmin: widget.isAdmin),
      context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId),
    ]);
    if (p.onboardingWorkflows.isNotEmpty) {
      _selectedWorkflowId ??= '${p.onboardingWorkflows.first['id']}';
      await p.loadChecklistTasks(_selectedWorkflowId!);
    }
  }

  void _openCreateWorkflowDialog() {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final empManualCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
        text: DateTime.now()
            .add(const Duration(days: 7))
            .toIso8601String()
            .substring(0, 10));

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Start Onboarding Workflow'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (emps.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: empId,
                    decoration: const InputDecoration(labelText: 'Employee'),
                    items: emps
                        .map((e) => DropdownMenuItem(
                              value: e.id,
                              child: Text('${e.fullName} (${e.employeeCode})'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => empId = v),
                  )
                else
                  TextField(
                    controller: empManualCtrl,
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Target Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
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
                final resolvedEmp = empId ?? empManualCtrl.text.trim();
                if (resolvedEmp.isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createOnboardingWorkflow({
                  'employeeId': resolvedEmp,
                  'officeId': _officeId,
                  'workflowType': 'ONBOARDING',
                  'targetDate': dateCtrl.text.trim(),
                  'notes': notesCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Onboarding workflow created');
                if (ok) _load();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddTaskDialog() {
    if (_selectedWorkflowId == null) return;
    final titleCtrl = TextEditingController();
    String category = 'HR';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Checklist Task'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Task Title'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'HR', child: Text('HR')),
                    DropdownMenuItem(value: 'IT', child: Text('IT & Assets')),
                    DropdownMenuItem(
                        value: 'DOCS', child: Text('Document Collection')),
                    DropdownMenuItem(
                        value: 'INDUCTION', child: Text('Induction')),
                  ],
                  onChanged: (v) => setS(() => category = v ?? 'HR'),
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
                if (titleCtrl.text.trim().isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.addChecklistTask(_selectedWorkflowId!, {
                  'title': titleCtrl.text.trim(),
                  'category': category,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                if (ok) _load();
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _openOffboardingDialog() {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final empManualCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final now = DateTime.now();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Initiate Offboarding'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (emps.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: empId,
                    decoration: const InputDecoration(labelText: 'Employee'),
                    items: emps
                        .map((e) => DropdownMenuItem(
                              value: e.id,
                              child: Text('${e.fullName} (${e.employeeCode})'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => empId = v),
                  )
                else
                  TextField(
                    controller: empManualCtrl,
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(labelText: 'Exit Reason'),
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
                final resolvedEmp = empId ?? empManualCtrl.text.trim();
                if (resolvedEmp.isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createOffboarding({
                  'employeeId': resolvedEmp,
                  'officeId': _officeId,
                  'resignationDate': now.toIso8601String().substring(0, 10),
                  'lastWorkingDay': now
                      .add(const Duration(days: 30))
                      .toIso8601String()
                      .substring(0, 10),
                  'reason': reasonCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Offboarding initiated');
                if (ok) _load();
              },
              child: const Text('Initiate'),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(bool ok, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Employee Onboarding Workflows',
          subtitle: 'Joining checklists, document collection & induction progress',
          trailing: widget.isAdmin
              ? Wrap(
                  spacing: 8,
                  children: [
                    CustomButton(
                      label: 'New Onboarding',
                      icon: Icons.person_add_alt_1_outlined,
                      onPressed: _openCreateWorkflowDialog,
                    ),
                    if (_selectedWorkflowId != null)
                      CustomButton(
                        label: 'Add Checklist Task',
                        icon: Icons.checklist_rounded,
                        onPressed: _openAddTaskDialog,
                      ),
                  ],
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.onboardingWorkflows.isEmpty)
                const Text('No onboarding workflows found.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: p.onboardingWorkflows.map((wf) {
                    final id = '${wf['id']}';
                    return ChoiceChip(
                      label: Text(
                          'Emp ${wf['employee_id']} • ${wf['progress_percent'] ?? 0}% (${wf['status']})'),
                      selected: id == _selectedWorkflowId,
                      onSelected: (_) {
                        setState(() => _selectedWorkflowId = id);
                        p.loadChecklistTasks(id);
                      },
                    );
                  }).toList(),
                ),
              if (p.checklistTasks.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...p.checklistTasks.map((t) {
                  final done = t['is_completed'] == true;
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: done,
                    title: Text('${t['title']}'),
                    subtitle: Text('Category: ${t['category']}'),
                    onChanged: (v) async {
                      if (await p.toggleChecklistTask(
                          '${t['id']}', v ?? false)) {
                        _load();
                      }
                    },
                  );
                }),
              ],
            ],
          ),
        ),
        if (widget.isAdmin) ...[
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Employee Offboarding & Clearance',
            subtitle:
                'Asset return, IT access revocation & final settlement status',
            trailing: CustomButton(
              label: 'Initiate Offboarding',
              icon: Icons.exit_to_app_rounded,
              onPressed: _openOffboardingDialog,
            ),
            child: p.offboardings.isEmpty
                ? const Text('No offboarding records.')
                : Column(
                    children: p.offboardings.map((ob) {
                      final id = '${ob['id']}';
                      final assetOk = ob['asset_clearance_done'] == true;
                      final itOk = ob['it_access_revoked'] == true;
                      final setOk = ob['final_settlement_done'] == true;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                    'Employee ${ob['employee_id']} • LWD: ${ob['last_working_day']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                StatusChip(label: '${ob['status']}'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                FilterChip(
                                  label: const Text('Assets Returned'),
                                  selected: assetOk,
                                  onSelected: (v) async {
                                    if (await p.updateOffboardingClearance(
                                        id, {'assetClearanceDone': v})) {
                                      _load();
                                    }
                                  },
                                ),
                                FilterChip(
                                  label: const Text('IT Access Revoked'),
                                  selected: itOk,
                                  onSelected: (v) async {
                                    if (await p.updateOffboardingClearance(
                                        id, {'itAccessRevoked': v})) {
                                      _load();
                                    }
                                  },
                                ),
                                FilterChip(
                                  label: const Text('Final Settlement'),
                                  selected: setOk,
                                  onSelected: (v) async {
                                    if (await p.updateOffboardingClearance(
                                        id, {'finalSettlementDone': v})) {
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ],
    );
  }
}
