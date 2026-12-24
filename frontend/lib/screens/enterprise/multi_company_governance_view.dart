import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 34: Multi-Company & Group Governance UI.
class MultiCompanyGovernanceView extends StatefulWidget {
  const MultiCompanyGovernanceView({super.key});

  @override
  State<MultiCompanyGovernanceView> createState() =>
      _MultiCompanyGovernanceViewState();
}

class _MultiCompanyGovernanceViewState
    extends State<MultiCompanyGovernanceView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    await context.read<AnalyticsGovernanceProvider>().loadGovernance();
  }

  void _openCreateGroupDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final hqCtrl = TextEditingController(text: 'Bengaluru');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Holding / Company Group'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Group Code')),
              const SizedBox(height: 10),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Group Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: hqCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Headquarters')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty ||
                  nameCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.createCompanyGroup({
                'code': codeCtrl.text.trim(),
                'name': nameCtrl.text.trim(),
                'headquartersLocation': hqCtrl.text.trim(),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Group created');
              if (ok) _load();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openCreateCompanyDialog() {
    final p = context.read<AnalyticsGovernanceProvider>();
    final officeId = context.read<OfficeProvider>().selectedOffice?.id ?? 'off-1';
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final currCtrl = TextEditingController(text: 'INR');
    final countryCtrl = TextEditingController(text: 'India');
    String? groupId = p.companyGroups.isNotEmpty
        ? '${p.companyGroups.first['id']}'
        : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Register Subsidiary Company'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.companyGroups.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: groupId,
                    decoration:
                        const InputDecoration(labelText: 'Parent Group'),
                    items: p.companyGroups
                        .map((g) => DropdownMenuItem(
                              value: '${g['id']}',
                              child: Text('${g['name']}'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => groupId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                    controller: codeCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Company Code')),
                const SizedBox(height: 10),
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Company Name')),
                const SizedBox(height: 10),
                TextField(
                    controller: currCtrl,
                    decoration: const InputDecoration(labelText: 'Currency')),
                const SizedBox(height: 10),
                TextField(
                    controller: countryCtrl,
                    decoration: const InputDecoration(labelText: 'Country')),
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
                    nameCtrl.text.trim().isEmpty) {
                  return;
                }
                final ok = await p.createCompany({
                  if (groupId != null) 'groupId': groupId,
                  'code': codeCtrl.text.trim(),
                  'name': nameCtrl.text.trim(),
                  'currency': currCtrl.text.trim(),
                  'country': countryCtrl.text.trim(),
                  'primaryOfficeId': officeId,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Company registered');
                if (ok) _load();
              },
              child: const Text('Register'),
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
    final p = context.watch<AnalyticsGovernanceProvider>();
    final rep = p.consolidatedReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (rep != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: rep.entries
                  .where((e) => e.value is num || e.value is String)
                  .map((e) => MetricTile(
                        label: e.key.replaceAll('_', ' ').toUpperCase(),
                        value: '${e.value}',
                        icon: Icons.corporate_fare_rounded,
                      ))
                  .toList(),
            ),
          ),
        EnterpriseCard(
          title: 'Corporate Groups & Entities',
          subtitle: 'Multi-company tenant isolation & consolidated group governance',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'New Group',
                icon: Icons.account_balance_outlined,
                onPressed: _openCreateGroupDialog,
              ),
              CustomButton(
                label: 'Add Company',
                icon: Icons.business_outlined,
                onPressed: _openCreateCompanyDialog,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.companyGroups.isNotEmpty) ...[
                const Text('Holding Groups',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ...p.companyGroups.map((g) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${g['code']} • ${g['name']}'),
                      subtitle: Text('HQ: ${g['headquarters_location'] ?? '-'}'),
                    )),
                const Divider(),
              ],
              const Text('Registered Companies',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (p.companies.isEmpty)
                const Text('No subsidiary companies registered yet.')
              else
                ...p.companies.map((c) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${c['code']} • ${c['name']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${c['country'] ?? '-'} • Currency: ${c['currency'] ?? 'INR'}'),
                      trailing: StatusChip(label: '${c['status'] ?? 'ACTIVE'}'),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}
