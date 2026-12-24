import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 3: Advanced Leave Policies & Accruals UI.
class LeavePoliciesView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const LeavePoliciesView({super.key, required this.isAdmin, this.officeId});

  @override
  State<LeavePoliciesView> createState() => _LeavePoliciesViewState();
}

class _LeavePoliciesViewState extends State<LeavePoliciesView> {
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
        .loadLeavePolicies(officeId: widget.officeId);
  }

  void _openCreatePolicyDialog() {
    final typeCtrl = TextEditingController();
    final quotaCtrl = TextEditingController(text: '18');
    final rateCtrl = TextEditingController(text: '1.5');
    final carryCtrl = TextEditingController(text: '5');
    final tenureCtrl = TextEditingController(text: '0');
    final consecCtrl = TextEditingController(text: '15');
    String freq = 'MONTHLY';
    bool encashable = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New Advanced Leave Policy'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: typeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Leave Type Name (e.g. Earned Leave)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: quotaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Annual Quota (days)'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: freq,
                    decoration: const InputDecoration(labelText: 'Accrual Frequency'),
                    items: const [
                      DropdownMenuItem(value: 'MONTHLY', child: Text('MONTHLY')),
                      DropdownMenuItem(value: 'QUARTERLY', child: Text('QUARTERLY')),
                      DropdownMenuItem(value: 'ANNUAL', child: Text('ANNUAL')),
                    ],
                    onChanged: (v) => setS(() => freq = v ?? 'MONTHLY'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Accrual Rate / Period'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: carryCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Carry Forward Days'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tenureCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min Tenure (days)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: consecCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Consecutive Days'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Leave Encashable'),
                    value: encashable,
                    onChanged: (v) => setS(() => encashable = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (typeCtrl.text.trim().isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createLeavePolicy({
                  'officeId': _officeId,
                  'leaveTypeName': typeCtrl.text.trim(),
                  'annualQuota': double.tryParse(quotaCtrl.text) ?? 12,
                  'accrualFrequency': freq,
                  'accrualRate': double.tryParse(rateCtrl.text) ?? 1,
                  'maxCarryForward': double.tryParse(carryCtrl.text) ?? 5,
                  'minTenureDays': int.tryParse(tenureCtrl.text) ?? 0,
                  'maxConsecutiveDays': int.tryParse(consecCtrl.text) ?? 15,
                  'encashable': encashable,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Leave policy created'
                      : (p.lastError ?? 'Failed to create policy')),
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

  void _openRunAccrualDialog(String policyId, String name) {
    final now = DateTime.now();
    final periodCtrl = TextEditingController(
        text: '${now.year}-${now.month.toString().padLeft(2, '0')}');
    final cfCtrl = TextEditingController(text: '0');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Run Accrual: $name'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: periodCtrl,
                decoration:
                    const InputDecoration(labelText: 'Period Label (YYYY-MM)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cfCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Carry Forward Days'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final p = context.read<WorkforceHrProvider>();
              final ok = await p.runLeaveAccrual(
                policyId,
                periodCtrl.text.trim(),
                double.tryParse(cfCtrl.text) ?? 0,
              );
              if (!mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ok
                    ? 'Accrual executed for ${periodCtrl.text}'
                    : (p.lastError ?? 'Accrual failed')),
                backgroundColor:
                    ok ? AppColors.successGreen : AppColors.dangerRed,
              ));
              if (ok) _load();
            },
            child: const Text('Run Accrual'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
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
          title: 'Leave Policies & Accrual Rules',
          subtitle: 'Annual quotas, monthly accruals, carry-forward & encashment',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'New Leave Policy',
                  icon: Icons.add,
                  onPressed: _openCreatePolicyDialog,
                )
              : null,
          child: p.leavePolicies.isEmpty
              ? const Text('No advanced leave policies configured.')
              : Column(
                  children: p.leavePolicies.map((pol) {
                    final id = '${pol['id']}';
                    final name = '${pol['leaveTypeName'] ?? pol['leave_type_name']}';
                    final enc = (pol['encashable'] ?? false) == true;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Quota: ${pol['annualQuota'] ?? pol['annual_quota']}d • ${pol['accrualFrequency'] ?? pol['accrual_frequency']} (${pol['accrualRate'] ?? pol['accrual_rate']}d) • Max CF: ${pol['maxCarryForward'] ?? pol['max_carry_forward']}d'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: enc ? 'ENCASHABLE' : 'STANDARD'),
                          if (widget.isAdmin)
                            OutlinedButton(
                              onPressed: () => _openRunAccrualDialog(id, name),
                              child: const Text('Run Accrual'),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'My Leave Accrual Ledger',
          subtitle: 'Accrued and carried-forward leave credits',
          child: p.myAccruals.isEmpty
              ? const Text('No accrual entries recorded yet.')
              : Column(
                  children: p.myAccruals
                      .map((a) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.account_balance_wallet_outlined,
                                color: AppColors.primaryBlue),
                            title: Text('Period ${a['periodLabel'] ?? a['period_label']}'),
                            subtitle: Text(
                                'Accrued: ${a['accruedDays'] ?? a['accrued_days']}d • Carried Forward: ${a['carriedForwardDays'] ?? a['carried_forward_days']}d'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
