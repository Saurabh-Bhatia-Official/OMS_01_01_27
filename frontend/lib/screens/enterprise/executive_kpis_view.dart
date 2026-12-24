import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 25: Custom Executive KPI Dashboards UI.
class ExecutiveKpisView extends StatefulWidget {
  final String? officeId;

  const ExecutiveKpisView({super.key, this.officeId});

  @override
  State<ExecutiveKpisView> createState() => _ExecutiveKpisViewState();
}

class _ExecutiveKpisViewState extends State<ExecutiveKpisView> {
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
        .loadKpis(officeId: widget.officeId);
  }

  void _openCreateKpiDialog() {
    final nameCtrl = TextEditingController();
    final keyCtrl = TextEditingController(text: 'ATTENDANCE_RATE');
    final targetCtrl = TextEditingController(text: '95');
    final unitCtrl = TextEditingController(text: '%');
    String category = 'Attendance';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Executive KPI Widget'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'KPI Name')),
                const SizedBox(height: 10),
                TextField(
                    controller: keyCtrl,
                    decoration: const InputDecoration(labelText: 'Metric Key')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Attendance', child: Text('Attendance')),
                    DropdownMenuItem(value: 'Payroll', child: Text('Payroll')),
                    DropdownMenuItem(
                        value: 'Recruitment', child: Text('Recruitment')),
                    DropdownMenuItem(
                        value: 'Performance', child: Text('Performance')),
                  ],
                  onChanged: (v) => setS(() => category = v ?? 'Attendance'),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: targetCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Target Value')),
                const SizedBox(height: 10),
                TextField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(labelText: 'Unit')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final p = context.read<AnalyticsGovernanceProvider>();
                final ok = await p.createKpi({
                  'officeId': _officeId,
                  'name': nameCtrl.text.trim(),
                  'metricKey': keyCtrl.text.trim(),
                  'category': category,
                  'targetValue': double.tryParse(targetCtrl.text) ?? 90,
                  'unit': unitCtrl.text.trim(),
                  'period': 'Monthly',
                  'pinned': true,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'KPI added' : (p.lastError ?? 'Failed')),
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

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    final dash = p.kpiDashboard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (dash != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: EnterpriseCard(
              title: 'Live Executive Snapshot',
              subtitle: 'Real-time cross-module KPIs',
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: dash.entries
                    .where((e) => e.value is num || e.value is String)
                    .map((e) => MetricTile(
                          label: e.key.replaceAll('_', ' ').toUpperCase(),
                          value: '${e.value}',
                          icon: Icons.speed_rounded,
                        ))
                    .toList(),
              ),
            ),
          ),
        EnterpriseCard(
          title: 'Configured KPI Widgets',
          subtitle: 'Custom executive targets & department comparisons',
          trailing: CustomButton(
            label: 'New KPI Widget',
            icon: Icons.add_chart_rounded,
            onPressed: _openCreateKpiDialog,
          ),
          child: p.kpiDefinitions.isEmpty
              ? const Text('No custom KPIs configured.')
              : Column(
                  children: p.kpiDefinitions
                      .map((k) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${k['name']} (${k['category']})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Target: ${k['target_value']} ${k['unit']} • Period: ${k['period']}'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: AppColors.dangerRed),
                              onPressed: () async {
                                if (await p.deleteKpi('${k['id']}')) _load();
                              },
                            ),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
