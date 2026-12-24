import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 16: Facility Maintenance & Vendor Logs UI.
class FacilitiesVendorsView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const FacilitiesVendorsView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<FacilitiesVendorsView> createState() => _FacilitiesVendorsViewState();
}

class _FacilitiesVendorsViewState extends State<FacilitiesVendorsView> {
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
        .read<FinanceOpsProvider>()
        .loadFacilities(officeId: widget.officeId);
  }

  void _openCreateVendorDialog() {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'HVAC & Electrical');
    final phoneCtrl = TextEditingController();
    final contactCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Facility Vendor'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Vendor Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: catCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Service Category')),
              const SizedBox(height: 10),
              TextField(
                  controller: contactCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Contact Person')),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.createVendor({
                'officeId': _officeId,
                'name': nameCtrl.text.trim(),
                'serviceCategory': catCtrl.text.trim(),
                'contactPerson': contactCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Vendor registered');
              if (ok) _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openCreateMaintDialog() {
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController(text: 'Floor 1');
    final catCtrl = TextEditingController(text: 'Electrical');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Maintenance Work Order'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Issue Title')),
              const SizedBox(height: 10),
              TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 10),
              TextField(
                  controller: locCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Location Detail')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.createMaintenanceRequest({
                'officeId': _officeId,
                'title': titleCtrl.text.trim(),
                'category': catCtrl.text.trim(),
                'locationDetail': locCtrl.text.trim(),
                'priority': 'High',
                'scheduledDate':
                    DateTime.now().toIso8601String().substring(0, 10),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Maintenance logged');
              if (ok) _load();
            },
            child: const Text('Create'),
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
    final p = context.watch<FinanceOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Facility Vendors',
          subtitle: 'Registered service providers, contracts & contacts',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'Add Vendor',
                  icon: Icons.storefront_outlined,
                  onPressed: _openCreateVendorDialog,
                )
              : null,
          child: p.vendors.isEmpty
              ? const Text('No vendors registered.')
              : Column(
                  children: p.vendors
                      .map((v) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${v['name']} (${v['service_category']})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'Contact: ${v['contact_person'] ?? '-'} • ${v['phone']}'),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Maintenance Work Orders',
          subtitle: 'Issue reporting, scheduling & completion tracking',
          trailing: CustomButton(
            label: 'Report Issue',
            icon: Icons.build_outlined,
            onPressed: _openCreateMaintDialog,
          ),
          child: p.maintenanceRequests.isEmpty
              ? const Text('No maintenance requests.')
              : Column(
                  children: p.maintenanceRequests.map((m) {
                    final status = '${m['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m['title']} • ${m['location_detail']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${m['category']} • Priority: ${m['priority']} • Scheduled: ${m['scheduled_date'] ?? '-'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (widget.isAdmin && status != 'Completed')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.updateMaintenanceStatus(
                                    '${m['id']}', 'Completed', null)) {
                                  _load();
                                }
                              },
                              child: const Text('Complete'),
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
