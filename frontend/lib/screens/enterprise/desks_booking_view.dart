import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 14: Desk & Conference Room Booking UI.
class DesksBookingView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const DesksBookingView({super.key, required this.isAdmin, this.officeId});

  @override
  State<DesksBookingView> createState() => _DesksBookingViewState();
}

class _DesksBookingViewState extends State<DesksBookingView> {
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
        .loadDesks(officeId: widget.officeId);
  }

  void _openCreateDeskDialog() {
    final codeCtrl = TextEditingController();
    final zoneCtrl = TextEditingController(text: 'Floor 2');
    final capCtrl = TextEditingController(text: '1');
    String type = 'Desk';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Desk / Conference Room'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: codeCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Code (e.g. D-201)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Resource Type'),
                  items: const [
                    DropdownMenuItem(value: 'Desk', child: Text('Hot Desk')),
                    DropdownMenuItem(
                        value: 'Conference Room',
                        child: Text('Conference Room')),
                  ],
                  onChanged: (v) => setS(() => type = v ?? 'Desk'),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: zoneCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Zone / Floor')),
                const SizedBox(height: 10),
                TextField(
                    controller: capCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Capacity')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (codeCtrl.text.trim().isEmpty) return;
                final p = context.read<FinanceOpsProvider>();
                final ok = await p.createDesk({
                  'officeId': _officeId,
                  'code': codeCtrl.text.trim(),
                  'zoneOrFloor': zoneCtrl.text.trim(),
                  'resourceType': type,
                  'capacity': int.tryParse(capCtrl.text) ?? 1,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Resource added');
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openBookDialog(String deskId, String code) {
    final dateCtrl = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    final startCtrl = TextEditingController(text: '10:00');
    final endCtrl = TextEditingController(text: '11:00');
    final purposeCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Book $code'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: dateCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
              const SizedBox(height: 10),
              TextField(
                  controller: startCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Start Time (HH:mm)')),
              const SizedBox(height: 10),
              TextField(
                  controller: endCtrl,
                  decoration:
                      const InputDecoration(labelText: 'End Time (HH:mm)')),
              const SizedBox(height: 10),
              TextField(
                  controller: purposeCtrl,
                  decoration: const InputDecoration(labelText: 'Purpose')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final p = context.read<FinanceOpsProvider>();
              final ok = await p.bookDesk({
                'deskId': deskId,
                'bookingDate': dateCtrl.text.trim(),
                'startTime': startCtrl.text.trim(),
                'endTime': endCtrl.text.trim(),
                'purpose': purposeCtrl.text.trim(),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Booked successfully');
              if (ok) _load();
            },
            child: const Text('Book'),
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
          title: 'Desks & Conference Rooms',
          subtitle: 'Capacity, conflict-free reservations & floor zones',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'Add Desk / Room',
                  icon: Icons.add,
                  onPressed: _openCreateDeskDialog,
                )
              : null,
          child: p.desks.isEmpty
              ? const Text('No desks or rooms configured.')
              : Column(
                  children: p.desks
                      .map((d) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                                '${d['code']} • ${d['resource_type']} (${d['zone_or_floor'] ?? '-'})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text('Capacity: ${d['capacity']}'),
                            trailing: OutlinedButton(
                              onPressed: () =>
                                  _openBookDialog('${d['id']}', '${d['code']}'),
                              child: const Text('Book'),
                            ),
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Reservations',
          subtitle: 'Active and cancelled desk/room bookings',
          child: p.deskBookings.isEmpty
              ? const Text('No bookings found.')
              : Column(
                  children: p.deskBookings.map((b) {
                    final status = '${b['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          'Resource ${b['desk_id']} • ${b['booking_date']} (${b['start_time']} - ${b['end_time']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${b['purpose'] ?? ''}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (status == 'Confirmed')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.cancelDeskBooking('${b['id']}')) {
                                  _load();
                                }
                              },
                              child: const Text('Cancel'),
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
