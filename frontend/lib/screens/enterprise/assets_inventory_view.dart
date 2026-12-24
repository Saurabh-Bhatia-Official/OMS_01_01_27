import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/employee_provider.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 11: Office Asset & IT Inventory Tracking UI.
class AssetsInventoryView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const AssetsInventoryView({super.key, required this.isAdmin, this.officeId});

  @override
  State<AssetsInventoryView> createState() => _AssetsInventoryViewState();
}

class _AssetsInventoryViewState extends State<AssetsInventoryView> {
  String _statusFilter = 'All';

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
    await Future.wait([
      context.read<FinanceOpsProvider>().loadAssets(officeId: widget.officeId),
      context.read<EmployeeProvider>().loadEmployees(officeId: widget.officeId),
    ]);
  }

  void _openRegisterAssetDialog() {
    final tagCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Laptop');
    final serialCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Office / IT Asset'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: tagCtrl,
                  decoration: const InputDecoration(labelText: 'Asset Tag')),
              const SizedBox(height: 10),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Asset Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 10),
              TextField(
                  controller: serialCtrl,
                  decoration: const InputDecoration(labelText: 'Serial Number')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (tagCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.createAsset({
                'officeId': _officeId,
                'assetTag': tagCtrl.text.trim(),
                'name': nameCtrl.text.trim(),
                'category': catCtrl.text.trim(),
                'serialNumber': serialCtrl.text.trim(),
                'purchaseDate':
                    DateTime.now().toIso8601String().substring(0, 10),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Asset registered');
              if (ok) _load();
            },
            child: const Text('Register'),
          ),
        ],
      ),
    );
  }

  void _openAssignDialog(String assetId, String name) {
    final emps = context.read<EmployeeProvider>().employees;
    String? empId = emps.isNotEmpty ? emps.first.id : null;
    final manualCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Assign $name'),
          content: SizedBox(
            width: 360,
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
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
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
                final resolved = empId ?? manualCtrl.text.trim();
                if (resolved.isEmpty) return;
                final p = context.read<FinanceOpsProvider>();
                final ok =
                    await p.assignAsset(assetId, resolved, notesCtrl.text.trim());
                if (!mounted) return;
                Navigator.pop(ctx);
                if (ok) _load();
              },
              child: const Text('Assign'),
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
    final filtered = p.assets.where((a) {
      if (_statusFilter == 'All') return true;
      return '${a['status']}'.toLowerCase() == _statusFilter.toLowerCase();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Office Asset & IT Inventory',
          subtitle: 'Asset registration, employee assignment, returns & warranty',
          trailing: Wrap(
            spacing: 8,
            children: [
              DropdownButton<String>(
                value: _statusFilter,
                items: const [
                  DropdownMenuItem(value: 'All', child: Text('All')),
                  DropdownMenuItem(value: 'Available', child: Text('Available')),
                  DropdownMenuItem(value: 'Assigned', child: Text('Assigned')),
                ],
                onChanged: (v) => setState(() => _statusFilter = v ?? 'All'),
              ),
              if (widget.isAdmin)
                CustomButton(
                  label: 'Register Asset',
                  icon: Icons.devices_other_outlined,
                  onPressed: _openRegisterAssetDialog,
                ),
            ],
          ),
          child: filtered.isEmpty
              ? const Text('No assets registered yet.')
              : Column(
                  children: filtered.map((a) {
                    final id = '${a['id']}';
                    final status = '${a['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${a['asset_tag']} • ${a['name']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${a['category']} • S/N: ${a['serial_number'] ?? '-'} • Assigned: ${a['assigned_employee_id'] ?? a['assigned_to_employee_id'] ?? 'Unassigned'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (widget.isAdmin && status == 'Available')
                            OutlinedButton(
                              onPressed: () =>
                                  _openAssignDialog(id, '${a['name']}'),
                              child: const Text('Assign'),
                            ),
                          if (widget.isAdmin && status == 'Assigned')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.returnAsset(
                                    id, 'Returned to IT inventory')) {
                                  _load();
                                }
                              },
                              child: const Text('Return'),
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
