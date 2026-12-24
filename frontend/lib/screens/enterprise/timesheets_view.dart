import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 5: Timesheets & Work-Hour Logging UI.
class TimesheetsView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const TimesheetsView({super.key, required this.isAdmin, this.officeId});

  @override
  State<TimesheetsView> createState() => _TimesheetsViewState();
}

class _TimesheetsViewState extends State<TimesheetsView> {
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
      p.loadTimesheets(officeId: widget.officeId, all: widget.isAdmin),
      p.loadProjects(officeId: widget.officeId),
    ]);
  }

  void _openLogDialog() {
    final p = context.read<WorkforceHrProvider>();
    final dateCtrl = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    final hoursCtrl = TextEditingController(text: '8');
    final descCtrl = TextEditingController();
    String? projectId =
        p.projects.isNotEmpty ? '${p.projects.first['id']}' : null;
    bool billable = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Log Work Hours'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.projects.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: projectId,
                    decoration: const InputDecoration(labelText: 'Project'),
                    items: p.projects
                        .map((pr) => DropdownMenuItem(
                              value: '${pr['id']}',
                              child: Text('${pr['name']}'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => projectId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Work Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Hours Logged (0-24)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Work Summary'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Billable Hours'),
                  value: billable,
                  onChanged: (v) => setS(() => billable = v),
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
                if (descCtrl.text.trim().isEmpty) return;
                final ok = await p.logTimesheet({
                  'officeId': _officeId,
                  if (projectId != null) 'projectId': projectId,
                  'workDate': dateCtrl.text.trim(),
                  'hoursLogged': double.tryParse(hoursCtrl.text) ?? 8,
                  'billable': billable,
                  'description': descCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Timesheet submitted'
                      : (p.lastError ?? 'Failed to log hours')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
    final sum = p.timesheetSummary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (sum != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                MetricTile(
                    label: 'Total Entries',
                    value: '${sum['total_entries'] ?? 0}',
                    icon: Icons.list_alt_rounded),
                MetricTile(
                    label: 'Total Hours',
                    value: '${sum['total_hours'] ?? 0}',
                    icon: Icons.access_time_rounded),
                MetricTile(
                    label: 'Billable Hours',
                    value: '${sum['billable_hours'] ?? 0}',
                    icon: Icons.attach_money_rounded),
              ],
            ),
          ),
        EnterpriseCard(
          title: 'Timesheets & Work-Hour Logs',
          subtitle: 'Project-wise time tracking, overtime & manager approvals',
          trailing: CustomButton(
            label: 'Log Hours',
            icon: Icons.add,
            onPressed: _openLogDialog,
          ),
          child: p.timesheets.isEmpty
              ? const Text('No timesheet entries found.')
              : Column(
                  children: p.timesheets.map((ts) {
                    final id = '${ts['id']}';
                    final status = '${ts['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${ts['work_date'] ?? ts['workDate']} • ${ts['hours_logged'] ?? ts['hoursLogged']} hrs (${(ts['billable'] == true) ? 'Billable' : 'Non-billable'})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${ts['description'] ?? ''}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (widget.isAdmin && status == 'Submitted') ...[
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check_circle_outline,
                                  color: AppColors.successGreen),
                              onPressed: () async {
                                if (await p.reviewTimesheet(id, 'Approved')) {
                                  _load();
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.cancel_outlined,
                                  color: AppColors.dangerRed),
                              onPressed: () async {
                                if (await p.reviewTimesheet(id, 'Rejected')) {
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
