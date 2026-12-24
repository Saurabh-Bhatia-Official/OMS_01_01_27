import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 13: Visitor & Front-Desk Management UI.
class VisitorsFrontdeskView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const VisitorsFrontdeskView(
      {super.key, required this.isAdmin, this.officeId});

  @override
  State<VisitorsFrontdeskView> createState() => _VisitorsFrontdeskViewState();
}

class _VisitorsFrontdeskViewState extends State<VisitorsFrontdeskView> {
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
        .loadVisitors(officeId: widget.officeId);
  }

  void _openCheckInDialog() {
    final nameCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    final hostCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Visitor Check-In & Pass'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Visitor Name')),
              const SizedBox(height: 10),
              TextField(
                  controller: companyCtrl,
                  decoration: const InputDecoration(labelText: 'Company')),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number')),
              const SizedBox(height: 10),
              TextField(
                  controller: purposeCtrl,
                  decoration: const InputDecoration(labelText: 'Purpose of Visit')),
              const SizedBox(height: 10),
              TextField(
                  controller: hostCtrl,
                  decoration: const InputDecoration(labelText: 'Host Name')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty ||
                  purposeCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.checkInVisitor({
                'officeId': _officeId,
                'visitorName': nameCtrl.text.trim(),
                'company': companyCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'purpose': purposeCtrl.text.trim(),
                'hostName': hostCtrl.text.trim(),
                'badgeCode':
                    'VIS-${DateTime.now().millisecondsSinceEpoch % 100000}',
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ok
                    ? 'Visitor checked in & badge generated'
                    : (p.lastError ?? 'Failed')),
                backgroundColor:
                    ok ? AppColors.successGreen : AppColors.dangerRed,
              ));
              if (ok) _load();
            },
            child: const Text('Check In'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FinanceOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Visitor & Front-Desk Registry',
          subtitle: 'Check-in, QR badge passes, host tracking & check-out',
          trailing: CustomButton(
            label: 'Check In Visitor',
            icon: Icons.badge_outlined,
            onPressed: _openCheckInDialog,
          ),
          child: p.visitors.isEmpty
              ? const Text('No visitor records found.')
              : Column(
                  children: p.visitors.map((v) {
                    final status = '${v['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${v['visitor_name']} (${v['company'] ?? 'Guest'}) • Badge: ${v['badge_code'] ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          'Purpose: ${v['purpose']} • Host: ${v['host_name'] ?? '-'} • Phone: ${v['phone']}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (status == 'Checked In')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.checkOutVisitor('${v['id']}')) {
                                  _load();
                                }
                              },
                              child: const Text('Check Out'),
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
