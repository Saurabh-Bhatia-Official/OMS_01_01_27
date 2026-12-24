import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 8: Training & Compliance Learning UI.
class TrainingComplianceView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const TrainingComplianceView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<TrainingComplianceView> createState() => _TrainingComplianceViewState();
}

class _TrainingComplianceViewState extends State<TrainingComplianceView> {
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
      p.loadTraining(officeId: widget.officeId),
      context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId),
    ]);
  }

  void _openCreateCourseDialog() {
    final codeCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Compliance');
    final hrsCtrl = TextEditingController(text: '2');
    bool mandatory = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Training Course'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Course Code'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Course Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hrsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Duration (hours)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mandatory Compliance Course'),
                  value: mandatory,
                  onChanged: (v) => setS(() => mandatory = v),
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
                if (codeCtrl.text.trim().isEmpty ||
                    titleCtrl.text.trim().isEmpty) {
                  return;
                }
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createTrainingCourse({
                  'officeId': _officeId,
                  'code': codeCtrl.text.trim(),
                  'title': titleCtrl.text.trim(),
                  'category': catCtrl.text.trim(),
                  'durationHours': double.tryParse(hrsCtrl.text) ?? 1,
                  'mandatory': mandatory,
                  'passScore': 70,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Training course created'
                      : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openEnrollDialog(String courseId, String title) {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final manualCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Enroll in $title'),
          content: SizedBox(
            width: 360,
            child: emps.isNotEmpty
                ? DropdownButtonFormField<String>(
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
                : TextField(
                    controller: manualCtrl,
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                  ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final resolved = empId ?? manualCtrl.text.trim();
                if (resolved.isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.enrollEmployee({
                  'courseId': courseId,
                  'employeeId': resolved,
                  'dueDate': DateTime.now()
                      .add(const Duration(days: 14))
                      .toIso8601String()
                      .substring(0, 10),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                if (ok) _load();
              },
              child: const Text('Enroll'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
    final comp = p.complianceSummary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (comp != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                MetricTile(
                    label: 'Courses',
                    value: '${comp['total_courses'] ?? p.trainingCourses.length}',
                    icon: Icons.school_outlined),
                MetricTile(
                    label: 'Enrollments',
                    value: '${comp['total_enrollments'] ?? 0}',
                    icon: Icons.people_outline),
                MetricTile(
                    label: 'Completed',
                    value: '${comp['completed_enrollments'] ?? 0}',
                    icon: Icons.verified_outlined),
              ],
            ),
          ),
        EnterpriseCard(
          title: 'Training & Compliance Courses',
          subtitle: 'Course catalog, mandatory compliance & assessments',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'New Course',
                  icon: Icons.add,
                  onPressed: _openCreateCourseDialog,
                )
              : null,
          child: p.trainingCourses.isEmpty
              ? const Text('No training courses configured.')
              : Column(
                  children: p.trainingCourses.map((c) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${c['code']} • ${c['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${c['category']} • ${c['duration_hours']}h • Pass Score: ${c['pass_score']}%'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(
                              label: (c['is_mandatory'] == true)
                                  ? 'MANDATORY'
                                  : 'OPTIONAL'),
                          if (widget.isAdmin)
                            OutlinedButton(
                              onPressed: () =>
                                  _openEnrollDialog('${c['id']}', '${c['title']}'),
                              child: const Text('Enroll'),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Enrollments & Learning Progress',
          subtitle: 'Track completion %, assessment scores & certifications',
          child: p.trainingEnrollments.isEmpty
              ? const Text('No enrollments yet.')
              : Column(
                  children: p.trainingEnrollments.map((en) {
                    final pct = (en['progress_percent'] as num?)?.toInt() ?? 0;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          'Employee ${en['employee_id']} • Course ${en['course_id']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Progress: $pct% • Score: ${en['assessment_score'] ?? '-'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${en['status']}'),
                          if (pct < 100)
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.updateEnrollment(
                                    '${en['id']}', 100, 90)) {
                                  _load();
                                }
                              },
                              child: const Text('Mark Complete'),
                            ),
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
