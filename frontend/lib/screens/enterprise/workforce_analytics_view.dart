import 'package:flutter/material.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:provider/provider.dart';

/// Module 24: Advanced Workforce Analytics UI.
class WorkforceAnalyticsView extends StatefulWidget {
  final String? officeId;

  const WorkforceAnalyticsView({super.key, this.officeId});

  @override
  State<WorkforceAnalyticsView> createState() => _WorkforceAnalyticsViewState();
}

class _WorkforceAnalyticsViewState extends State<WorkforceAnalyticsView> {
  int _days = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    await context
        .read<AnalyticsGovernanceProvider>()
        .loadWorkforceAnalytics(officeId: widget.officeId, days: _days);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    final data = p.workforceAnalytics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Advanced Workforce Analytics',
          subtitle:
              'Attendance trends, productivity, leave utilization & attrition metrics',
          trailing: DropdownButton<int>(
            value: _days,
            items: const [
              DropdownMenuItem(value: 7, child: Text('Last 7 Days')),
              DropdownMenuItem(value: 30, child: Text('Last 30 Days')),
              DropdownMenuItem(value: 90, child: Text('Last 90 Days')),
            ],
            onChanged: (v) {
              setState(() => _days = v ?? 30);
              _load();
            },
          ),
          child: data == null
              ? const Text('Loading workforce analytics...')
              : Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: data.entries
                      .where((e) => e.value is num || e.value is String)
                      .map((e) => MetricTile(
                            label: e.key.replaceAll('_', ' ').toUpperCase(),
                            value: '${e.value}',
                            icon: Icons.analytics_outlined,
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
