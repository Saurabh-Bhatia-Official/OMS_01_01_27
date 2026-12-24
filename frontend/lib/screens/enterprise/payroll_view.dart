import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 9: Payroll Processing, Configurable Statutory Rules & Salary Structures UI.
class PayrollView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const PayrollView({super.key, required this.isAdmin, this.officeId});

  @override
  State<PayrollView> createState() => _PayrollViewState();
}

class _PayrollViewState extends State<PayrollView> {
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
    final p = context.read<FinanceOpsProvider>();
    await Future.wait([
      p.loadPayroll(officeId: widget.officeId, isAdmin: widget.isAdmin),
      if (widget.isAdmin)
        context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId),
    ]);
  }

  void _openStatutoryRuleDialog() {
    final jurCtrl = TextEditingController(text: 'IN-KA');
    final nameCtrl = TextEditingController();
    final pfCtrl = TextEditingController(text: '12');
    final ptCtrl = TextEditingController(text: '200');
    final taxCtrl = TextEditingController(text: '10');
    final otCtrl = TextEditingController(text: '350');
    final daysCtrl = TextEditingController(text: '22');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configure Statutory Rule'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: jurCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Jurisdiction Code (e.g. IN-KA, US-CA)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Rule Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pfCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'PF / Social Security %'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ptCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Professional Tax (Flat)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: taxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Income Tax / TDS %'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: otCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Overtime Hourly Rate'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Standard Work Days / Month'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  jurCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.upsertStatutoryRule({
                'officeId': _officeId,
                'jurisdiction': jurCtrl.text.trim(),
                'ruleName': nameCtrl.text.trim(),
                'pfRatePercent': double.tryParse(pfCtrl.text) ?? 0,
                'professionalTaxFlat': double.tryParse(ptCtrl.text) ?? 0,
                'taxRatePercent': double.tryParse(taxCtrl.text) ?? 0,
                'overtimeHourlyRate': double.tryParse(otCtrl.text) ?? 0,
                'standardWorkDays': int.tryParse(daysCtrl.text) ?? 22,
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Statutory rule saved');
              if (ok) _load();
            },
            child: const Text('Save Rule'),
          ),
        ],
      ),
    );
  }

  void _openSalaryStructureDialog() {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final manualCtrl = TextEditingController();
    final basicCtrl = TextEditingController(text: '50000');
    final hraCtrl = TextEditingController(text: '20000');
    final specCtrl = TextEditingController(text: '10000');
    final transCtrl = TextEditingController(text: '3000');
    final currencyCtrl = TextEditingController(text: 'INR');

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Save Salary Structure'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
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
                      controller: manualCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Employee ID'),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: currencyCtrl,
                    decoration: const InputDecoration(labelText: 'Currency'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: basicCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Basic Salary'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: hraCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'HRA'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: specCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Special Allowance'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: transCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Transport Allowance'),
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
                final resolved = empId ?? manualCtrl.text.trim();
                if (resolved.isEmpty) return;
                final p = context.read<FinanceOpsProvider>();
                final ok = await p.upsertSalaryStructure({
                  'employeeId': resolved,
                  'officeId': _officeId,
                  'currency': currencyCtrl.text.trim(),
                  'basicSalary': double.tryParse(basicCtrl.text) ?? 0,
                  'hra': double.tryParse(hraCtrl.text) ?? 0,
                  'specialAllowance': double.tryParse(specCtrl.text) ?? 0,
                  'transportAllowance': double.tryParse(transCtrl.text) ?? 0,
                  'effectiveFrom':
                      DateTime.now().toIso8601String().substring(0, 10),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Salary structure saved');
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openRunPayrollDialog() {
    final p = context.read<FinanceOpsProvider>();
    final now = DateTime.now();
    final monthCtrl = TextEditingController(
        text: '${now.year}-${now.month.toString().padLeft(2, '0')}');
    final bonusCtrl = TextEditingController(text: '0');
    String? ruleId = p.statutoryRules.isNotEmpty
        ? '${p.statutoryRules.first['id']}'
        : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Run Monthly Payroll'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: monthCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Payroll Month (YYYY-MM)'),
                ),
                const SizedBox(height: 10),
                if (p.statutoryRules.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: ruleId,
                    decoration:
                        const InputDecoration(labelText: 'Statutory Rule'),
                    items: p.statutoryRules
                        .map((r) => DropdownMenuItem(
                              value: '${r['id']}',
                              child: Text(
                                  '${r['jurisdiction']} • ${r['rule_name']}'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => ruleId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: bonusCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Default Bonus Amount'),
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
                final ok = await p.runPayroll({
                  'officeId': _officeId,
                  'payrollMonth': monthCtrl.text.trim(),
                  if (ruleId != null) 'statutoryRuleId': ruleId,
                  'bonusAmount': double.tryParse(bonusCtrl.text) ?? 0,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Payroll run generated');
                if (ok) _load();
              },
              child: const Text('Generate Payroll'),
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
    final p = context.watch<FinanceOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (widget.isAdmin) ...[
          EnterpriseCard(
            title: 'Configurable Jurisdiction Statutory Rules',
            subtitle: 'PF %, Professional Tax, TDS & Overtime rates (no hardcoded tax)',
            trailing: CustomButton(
              label: 'Add Statutory Rule',
              icon: Icons.gavel_outlined,
              onPressed: _openStatutoryRuleDialog,
            ),
            child: p.statutoryRules.isEmpty
                ? const Text('No statutory rules configured yet.')
                : Column(
                    children: p.statutoryRules
                        .map((r) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                  '${r['jurisdiction']} • ${r['rule_name']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                  'PF: ${r['pf_rate_percent']}% • PT: ${r['professional_tax_flat']} • Tax: ${r['tax_rate_percent']}% • OT/hr: ${r['overtime_hourly_rate']}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.dangerRed),
                                onPressed: () async {
                                  if (await p.deleteStatutoryRule('${r['id']}')) {
                                    _load();
                                  }
                                },
                              ),
                            ))
                        .toList(),
                  ),
          ),
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Salary Structures & Payroll Runs',
            subtitle:
                'Attendance-based deductions, overtime, bonuses & finalization',
            trailing: Wrap(
              spacing: 8,
              children: [
                CustomButton(
                  label: 'Set Salary Structure',
                  icon: Icons.account_balance_outlined,
                  onPressed: _openSalaryStructureDialog,
                ),
                CustomButton(
                  label: 'Run Payroll',
                  icon: Icons.play_arrow_rounded,
                  onPressed: _openRunPayrollDialog,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Configured Salary Structures: ${p.salaryStructures.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (p.payrollRuns.isEmpty)
                  const Text('No payroll runs generated yet.')
                else
                  ...p.payrollRuns.map((run) {
                    final status = '${run['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          'Month ${run['payroll_month']} • ${run['total_employees']} Employees',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Gross: ${run['total_gross']} • Deductions: ${run['total_deductions']} • Net: ${run['total_net']}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (status != 'Finalized')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.finalizePayrollRun('${run['id']}')) {
                                  _load();
                                }
                              },
                              child: const Text('Finalize'),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        EnterpriseCard(
          title: 'Payslips',
          subtitle: 'Generated & issued employee payslips',
          child: p.payslips.isEmpty
              ? const Text('No payslips available.')
              : Column(
                  children: p.payslips
                      .map((ps) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${ps['payroll_month']} • Employee ${ps['employee_id']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Basic: ${ps['basic_salary']} • Gross: ${ps['gross_salary']} • Ded: ${ps['deductions']} • Net: ${ps['net_salary']}'),
                            trailing: StatusChip(label: '${ps['status']}'),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
