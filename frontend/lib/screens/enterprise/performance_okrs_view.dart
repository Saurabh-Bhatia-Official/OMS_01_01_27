import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 7: Performance Appraisals & OKRs UI.
class PerformanceOkrsView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const PerformanceOkrsView({super.key, required this.isAdmin, this.officeId});

  @override
  State<PerformanceOkrsView> createState() => _PerformanceOkrsViewState();
}

class _PerformanceOkrsViewState extends State<PerformanceOkrsView> {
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
      p.loadPerformanceOkrs(officeId: widget.officeId),
      context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId),
    ]);
  }

  void _openCreateReviewDialog() {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final empManualCtrl = TextEditingController();
    final cycleCtrl = TextEditingController(text: '2026-Q4');
    final selfCtrl = TextEditingController(text: '4.2');
    final mgrCtrl = TextEditingController(text: '4.5');
    final commentsCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New Performance Appraisal'),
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
                  controller: cycleCtrl,
                  decoration: const InputDecoration(labelText: 'Review Cycle'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: selfCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Self Rating (1-5)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: mgrCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Manager Rating (1-5)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commentsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Feedback / Comments'),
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
                final ok = await p.createPerformanceReview({
                  'employeeId': resolvedEmp,
                  'officeId': _officeId,
                  'cycleName': cycleCtrl.text.trim(),
                  'selfRating': double.tryParse(selfCtrl.text),
                  'managerRating': double.tryParse(mgrCtrl.text),
                  'comments': commentsCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Appraisal saved');
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateOkrDialog() {
    final titleCtrl = TextEditingController();
    final periodCtrl = TextEditingController(text: '2026-Q4');
    final descCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create OKR Objective'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Objective Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: periodCtrl,
                decoration: const InputDecoration(labelText: 'Period (e.g. 2026-Q4)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final p = context.read<WorkforceHrProvider>();
              final ok = await p.createObjective({
                'officeId': _officeId,
                'title': titleCtrl.text.trim(),
                'periodLabel': periodCtrl.text.trim(),
                'description': descCtrl.text.trim(),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'OKR objective created');
              if (ok) _load();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openAddKeyResultDialog(String objId) {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '100');
    final unitCtrl = TextEditingController(text: '%');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Key Result'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Key Result Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Target Value'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unitCtrl,
                decoration: const InputDecoration(labelText: 'Unit (e.g. %, deals)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final p = context.read<WorkforceHrProvider>();
              final ok = await p.addKeyResult(objId, {
                'title': titleCtrl.text.trim(),
                'targetValue': double.tryParse(targetCtrl.text) ?? 100,
                'currentValue': 0,
                'unit': unitCtrl.text.trim(),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              if (ok) _load();
            },
            child: const Text('Add'),
          ),
        ],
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
          title: 'Objectives & Key Results (OKRs)',
          subtitle: 'Goal alignment, KPI tracking & automated progress %',
          trailing: CustomButton(
            label: 'New Objective',
            icon: Icons.flag_outlined,
            onPressed: _openCreateOkrDialog,
          ),
          child: p.objectives.isEmpty
              ? const Text('No OKRs defined yet.')
              : Column(
                  children: p.objectives.map((obj) {
                    final krs = (obj['keyResults'] as List?) ?? [];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                              Expanded(
                                child: Text(
                                    '${obj['title']} (${obj['period_label']})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ),
                              StatusChip(
                                  label:
                                      '${obj['progress_percent'] ?? 0}% • ${obj['status']}'),
                              TextButton(
                                onPressed: () =>
                                    _openAddKeyResultDialog('${obj['id']}'),
                                child: const Text('+ Key Result'),
                              ),
                            ],
                          ),
                          if (krs.isNotEmpty)
                            ...krs.map((kr) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${kr['title']}'),
                                  subtitle: Text(
                                      '${kr['current_value']} / ${kr['target_value']} ${kr['unit']}'),
                                  trailing: OutlinedButton(
                                    onPressed: () async {
                                      final next = (num.tryParse(
                                                  '${kr['current_value']}') ??
                                              0) +
                                          10;
                                      if (await p.updateKeyResult(
                                          '${kr['id']}', next.toDouble())) {
                                        _load();
                                      }
                                    },
                                    child: const Text('+10'),
                                  ),
                                )),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Performance Appraisals',
          subtitle: 'Review cycles, self & manager ratings and weighted final scores',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'New Appraisal',
                  icon: Icons.star_rate_outlined,
                  onPressed: _openCreateReviewDialog,
                )
              : null,
          child: p.performanceReviews.isEmpty
              ? const Text('No performance reviews recorded.')
              : Column(
                  children: p.performanceReviews
                      .map((rev) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                'Employee ${rev['employee_id']} • Cycle ${rev['cycle_name']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Self: ${rev['self_rating'] ?? '-'} • Manager: ${rev['manager_rating'] ?? '-'} • Final: ${rev['final_rating'] ?? '-'}'),
                            trailing: StatusChip(label: '${rev['status']}'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
