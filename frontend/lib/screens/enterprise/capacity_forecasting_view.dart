import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 32: Shift & Workforce Capacity Forecasting UI.
class CapacityForecastingView extends StatefulWidget {
  final String? officeId;

  const CapacityForecastingView({super.key, this.officeId});

  @override
  State<CapacityForecastingView> createState() =>
      _CapacityForecastingViewState();
}

class _CapacityForecastingViewState extends State<CapacityForecastingView> {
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
        .loadForecasting(officeId: widget.officeId);
  }

  void _openCreateForecastDialog() {
    final deptCtrl = TextEditingController(text: 'Operations');
    final shiftCtrl = TextEditingController(text: 'Morning Shift');
    final reqCtrl = TextEditingController(text: '12');
    final dateCtrl = TextEditingController(
        text: DateTime.now()
            .add(const Duration(days: 1))
            .toIso8601String()
            .substring(0, 10));

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Capacity Forecast'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(labelText: 'Department')),
              const SizedBox(height: 10),
              TextField(
                  controller: shiftCtrl,
                  decoration: const InputDecoration(labelText: 'Shift Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Forecast Date (YYYY-MM-DD)')),
              const SizedBox(height: 10),
              TextField(
                  controller: reqCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Required Headcount')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (deptCtrl.text.trim().isEmpty) return;
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.createForecast({
                'officeId': _officeId,
                'department': deptCtrl.text.trim(),
                'forecastDate': dateCtrl.text.trim(),
                'shiftName': shiftCtrl.text.trim(),
                'requiredHeadcount': int.tryParse(reqCtrl.text) ?? 10,
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    ok ? 'Forecast saved' : (p.lastError ?? 'Failed')),
                backgroundColor:
                    ok ? AppColors.successGreen : AppColors.dangerRed,
              ));
              if (ok) _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AnalyticsGovernanceProvider>();
    final sum = p.forecastSummary;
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
              children: sum.entries
                  .where((e) => e.value is num || e.value is String)
                  .map((e) => MetricTile(
                        label: e.key.replaceAll('_', ' ').toUpperCase(),
                        value: '${e.value}',
                        icon: Icons.trending_up_rounded,
                      ))
                  .toList(),
            ),
          ),
        EnterpriseCard(
          title: 'Shift & Workforce Capacity Forecasts',
          subtitle:
              'Headcount demand vs scheduled availability & overtime risk',
          trailing: CustomButton(
            label: 'New Forecast',
            icon: Icons.add,
            onPressed: _openCreateForecastDialog,
          ),
          child: p.forecasts.isEmpty
              ? const Text('No capacity forecasts created yet.')
              : Column(
                  children: p.forecasts
                      .map((f) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${f['department']} • ${f['shift_name'] ?? 'Shift'} (${f['forecast_date']})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Required: ${f['required_headcount']} • Available: ${f['available_headcount'] ?? 0}'),
                            trailing: StatusChip(
                                label: '${f['status'] ?? 'Planned'}'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
