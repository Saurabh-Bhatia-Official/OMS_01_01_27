import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 20: Recruitment & Applicant Tracking System (ATS) UI.
class RecruitmentAtsView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const RecruitmentAtsView({super.key, required this.isAdmin, this.officeId});

  @override
  State<RecruitmentAtsView> createState() => _RecruitmentAtsViewState();
}

class _RecruitmentAtsViewState extends State<RecruitmentAtsView> {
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
        .read<AnalyticsGovernanceProvider>()
        .loadAts(officeId: widget.officeId);
  }

  void _openCreateJobDialog() {
    final codeCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'Engineering');
    final openCtrl = TextEditingController(text: '2');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Post New Job'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Job Code')),
              const SizedBox(height: 10),
              TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Job Title')),
              const SizedBox(height: 10),
              TextField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(labelText: 'Department')),
              const SizedBox(height: 10),
              TextField(
                  controller: openCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Openings')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty ||
                  titleCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.createJobPosting({
                'officeId': _officeId,
                'jobCode': codeCtrl.text.trim(),
                'title': titleCtrl.text.trim(),
                'department': deptCtrl.text.trim(),
                'employmentType': 'Full-Time',
                'openings': int.tryParse(openCtrl.text) ?? 1,
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Job posted');
              if (ok) _load();
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }

  void _openAddCandidateDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final skillsCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Candidate'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 10),
              TextField(
                  controller: skillsCtrl,
                  decoration: const InputDecoration(labelText: 'Skills')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  emailCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.createCandidate({
                'fullName': nameCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'skills': skillsCtrl.text.trim(),
                'experienceYears': 3,
                'source': 'Direct',
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Candidate registered');
              if (ok) _load();
            },
            child: const Text('Save'),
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
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (p.atsPipeline.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: p.atsPipeline
                  .map((st) => MetricTile(
                        label: '${st['stage']}',
                        value: '${st['count']}',
                        icon: Icons.person_search_outlined,
                      ))
                  .toList(),
            ),
          ),
        EnterpriseCard(
          title: 'Job Postings & Candidates',
          subtitle: 'Manage open requisitions & applicant pipeline',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Post Job',
                icon: Icons.work_outline_rounded,
                onPressed: _openCreateJobDialog,
              ),
              CustomButton(
                label: 'Add Candidate',
                icon: Icons.person_add_outlined,
                onPressed: _openAddCandidateDialog,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.jobPostings.isEmpty)
                const Text('No job postings yet.')
              else
                ...p.jobPostings.map((j) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${j['job_code']} • ${j['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${j['department']} • Openings: ${j['openings']}'),
                      trailing: StatusChip(label: '${j['status']}'),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Applicant Pipeline & Onboarding Conversion',
          subtitle: 'Advance stages or convert hired candidates to onboarding',
          child: p.applications.isEmpty
              ? const Text('No applications submitted yet.')
              : Column(
                  children: p.applications.map((a) {
                    final id = '${a['id']}';
                    final stage = '${a['stage']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${a['candidate_name'] ?? a['candidate_id']} → ${a['job_title'] ?? a['job_posting_id']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Stage: $stage'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: stage),
                          if (stage != 'Hired')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.convertCandidateToOnboarding(id)) {
                                  _toast(true, 'Converted to Onboarding!');
                                  _load();
                                }
                              },
                              child: const Text('Hire & Onboard'),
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
