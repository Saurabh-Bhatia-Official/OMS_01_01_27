import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 19: Employee Engagement & Pulse Surveys UI.
class SurveysEngagementView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const SurveysEngagementView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<SurveysEngagementView> createState() => _SurveysEngagementViewState();
}

class _SurveysEngagementViewState extends State<SurveysEngagementView> {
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
    await context.read<AnalyticsGovernanceProvider>().loadSurveys();
  }

  void _openCreateSurveyDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool anonymous = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Pulse Survey'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Survey Title')),
                const SizedBox(height: 10),
                TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Anonymous Responses'),
                  value: anonymous,
                  onChanged: (v) => setS(() => anonymous = v),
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
                final p = context.read<AnalyticsGovernanceProvider>();
                final ok = await p.createSurvey({
                  'officeId': _officeId,
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'anonymous': anonymous,
                  'closesAt': DateTime.now()
                      .add(const Duration(days: 14))
                      .toIso8601String()
                      .substring(0, 10),
                  'questions': [
                    {
                      'id': 'q1',
                      'prompt': 'Overall workplace satisfaction (1-5)',
                      'type': 'rating'
                    }
                  ],
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content:
                      Text(ok ? 'Survey published' : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
  }

  void _openRespondDialog(String surveyId, String title) {
    int rating = 5;
    final feedbackCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Respond: $title'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: rating,
                  decoration:
                      const InputDecoration(labelText: 'Satisfaction Score (1-5)'),
                  items: [1, 2, 3, 4, 5]
                      .map((r) => DropdownMenuItem(value: r, child: Text('$r')))
                      .toList(),
                  onChanged: (v) => setS(() => rating = v ?? 5),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: feedbackCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Feedback'),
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
                final p = context.read<AnalyticsGovernanceProvider>();
                final ok = await p.submitSurveyResponse(surveyId, {
                  'overallScore': rating,
                  'answers': {
                    'rating': rating,
                    'feedback': feedbackCtrl.text.trim()
                  },
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Thank you for your feedback!'
                      : (p.lastError ?? 'Failed')),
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
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Employee Engagement & Pulse Surveys',
          subtitle: 'Polls, anonymous feedback & satisfaction analytics',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'New Survey',
                  icon: Icons.poll_outlined,
                  onPressed: _openCreateSurveyDialog,
                )
              : null,
          child: p.surveys.isEmpty
              ? const Text('No active pulse surveys.')
              : Column(
                  children: p.surveys.map((s) {
                    final id = '${s['id']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${s['description'] ?? ''} • Closes: ${s['closes_at'] ?? '-'} • ${(s['is_anonymous'] == true) ? 'Anonymous' : 'Named'}'),
                      trailing: Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                _openRespondDialog(id, '${s['title']}'),
                            child: const Text('Respond'),
                          ),
                          if (widget.isAdmin)
                            OutlinedButton(
                              onPressed: () => p.loadSurveyResults(id),
                              child: const Text('Results'),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        if (p.surveyResults != null) ...[
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Survey Results Summary',
            child: Text(
              'Responses: ${p.surveyResults!['totalResponses'] ?? p.surveyResults!['responseCount'] ?? 0} • Avg Score: ${p.surveyResults!['averageScore'] ?? '-'}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}
