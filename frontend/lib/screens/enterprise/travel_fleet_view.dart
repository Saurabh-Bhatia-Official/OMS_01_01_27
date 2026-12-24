import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/analytics_governance_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 22: Travel & Fleet Desk Management UI.
class TravelFleetView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const TravelFleetView({super.key, required this.isAdmin, this.officeId});

  @override
  State<TravelFleetView> createState() => _TravelFleetViewState();
}

class _TravelFleetViewState extends State<TravelFleetView> {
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
        .loadTravelFleet(officeId: widget.officeId, isAdmin: widget.isAdmin);
  }

  void _openTravelDialog() {
    final originCtrl = TextEditingController(text: 'Bengaluru');
    final destCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '15000');
    final now = DateTime.now();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Business Travel Request'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: originCtrl,
                  decoration: const InputDecoration(labelText: 'Origin City')),
              const SizedBox(height: 10),
              TextField(
                  controller: destCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Destination City')),
              const SizedBox(height: 10),
              TextField(
                  controller: purposeCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Travel Purpose')),
              const SizedBox(height: 10),
              TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Estimated Budget')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (destCtrl.text.trim().isEmpty ||
                  purposeCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.submitTravelRequest({
                'officeId': _officeId,
                'origin': originCtrl.text.trim(),
                'destination': destCtrl.text.trim(),
                'departureDate': now.toIso8601String().substring(0, 10),
                'returnDate': now
                    .add(const Duration(days: 2))
                    .toIso8601String()
                    .substring(0, 10),
                'purpose': purposeCtrl.text.trim(),
                'estimatedBudget': double.tryParse(budgetCtrl.text) ?? 0,
                'travelMode': 'Flight',
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Travel request submitted');
              if (ok) _load();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _openRegisterVehicleDialog() {
    final regCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final typeCtrl = TextEditingController(text: 'Sedan');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Fleet Vehicle'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: regCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Registration Number')),
              const SizedBox(height: 10),
              TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Make & Model')),
              const SizedBox(height: 10),
              TextField(
                  controller: typeCtrl,
                  decoration: const InputDecoration(labelText: 'Vehicle Type')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (regCtrl.text.trim().isEmpty ||
                  modelCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<AnalyticsGovernanceProvider>();
              final ok = await p.registerVehicle({
                'officeId': _officeId,
                'registrationNumber': regCtrl.text.trim(),
                'vehicleType': typeCtrl.text.trim(),
                'makeModel': modelCtrl.text.trim(),
                'capacity': 4,
                'odometerKm': 1200,
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Vehicle registered');
              if (ok) _load();
            },
            child: const Text('Save'),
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
    final p = context.watch<AnalyticsGovernanceProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Business Travel Requests',
          subtitle: 'Itinerary approvals, estimated budgets & travel modes',
          trailing: CustomButton(
            label: 'New Travel Request',
            icon: Icons.flight_takeoff_rounded,
            onPressed: _openTravelDialog,
          ),
          child: p.travelRequests.isEmpty
              ? const Text('No travel requests found.')
              : Column(
                  children: p.travelRequests.map((tr) {
                    final id = '${tr['id']}';
                    final status = '${tr['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${tr['origin']} → ${tr['destination']} (${tr['travel_mode'] ?? 'Travel'})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${tr['departure_date']} to ${tr['return_date']} • Budget: ${tr['estimated_budget']} • ${tr['purpose']}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          if (widget.isAdmin && status == 'Pending') ...[
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check_circle_outline,
                                  color: AppColors.successGreen),
                              onPressed: () async {
                                if (await p.reviewTravelRequest(
                                    id, 'Approved', 'Approved')) {
                                  _load();
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.cancel_outlined,
                                  color: AppColors.dangerRed),
                              onPressed: () async {
                                if (await p.reviewTravelRequest(
                                    id, 'Rejected', 'Rejected')) {
                                  _load();
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        if (widget.isAdmin) ...[
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Fleet & Vehicles',
            subtitle: 'Registered company vehicles, capacity & odometer tracking',
            trailing: CustomButton(
              label: 'Add Vehicle',
              icon: Icons.directions_car_outlined,
              onPressed: _openRegisterVehicleDialog,
            ),
            child: p.fleetVehicles.isEmpty
                ? const Text('No fleet vehicles registered.')
                : Column(
                    children: p.fleetVehicles
                        .map((v) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                  '${v['registration_number']} • ${v['make_model']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                  '${v['vehicle_type']} • Seats: ${v['capacity']} • Odometer: ${v['odometer_km']} km'),
                              trailing: StatusChip(label: '${v['status']}'),
                            ))
                        .toList(),
                  ),
          ),
        ],
      ],
    );
  }
}
