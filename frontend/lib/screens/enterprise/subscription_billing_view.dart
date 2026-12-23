import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 7: Subscription, Licensing & Seat Billing UI.
class SubscriptionBillingView extends StatefulWidget {
  const SubscriptionBillingView({super.key});

  @override
  State<SubscriptionBillingView> createState() => _SubscriptionBillingViewState();
}

class _SubscriptionBillingViewState extends State<SubscriptionBillingView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadBillingModule();
    });
  }

  void _openCreatePlanDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController(text: '4999');
    final annualCtrl = TextEditingController(text: '49990');
    final seatsCtrl = TextEditingController(text: '50');
    final officesCtrl = TextEditingController(text: '5');
    final modsCtrl = TextEditingController(text: '01-50');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Subscription Plan'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Plan Code (e.g. PRO_50)')),
                const SizedBox(height: 8),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Plan Name')),
                const SizedBox(height: 8),
                TextField(controller: monthlyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Price (INR)')),
                const SizedBox(height: 8),
                TextField(controller: annualCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Annual Price (INR)')),
                const SizedBox(height: 8),
                TextField(controller: seatsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Seats')),
                const SizedBox(height: 8),
                TextField(controller: officesCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Offices')),
                const SizedBox(height: 8),
                TextField(controller: modsCtrl, decoration: const InputDecoration(labelText: 'Modules Included (e.g. 01-15 or 01-50)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
              final ent = context.read<EnterpriseProvider>();
              final ok = await ent.createPlan({
                'planCode': codeCtrl.text.trim(),
                'name': nameCtrl.text.trim(),
                'monthlyPrice': double.tryParse(monthlyCtrl.text.trim()) ?? 0,
                'annualPrice': double.tryParse(annualCtrl.text.trim()) ?? 0,
                'currency': 'INR',
                'maxSeats': int.tryParse(seatsCtrl.text.trim()) ?? 25,
                'maxOffices': int.tryParse(officesCtrl.text.trim()) ?? 1,
                'modulesIncluded': modsCtrl.text.trim(),
              });
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              showEntSnack(context, ok, 'Plan created', ent.lastError);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ).whenComplete(() {
      codeCtrl.dispose();
      nameCtrl.dispose();
      monthlyCtrl.dispose();
      annualCtrl.dispose();
      seatsCtrl.dispose();
      officesCtrl.dispose();
      modsCtrl.dispose();
    });
  }

  void _openSubscribeDialog(String planId, String planName) {
    final orgCtrl = TextEditingController(text: 'OMS Enterprise');
    final seatsCtrl = TextEditingController(text: '25');
    String cycle = 'MONTHLY';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Activate Subscription — $planName'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: orgCtrl, decoration: const InputDecoration(labelText: 'Organization Name')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: cycle,
                  decoration: const InputDecoration(labelText: 'Billing Cycle'),
                  items: const [
                    DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')),
                    DropdownMenuItem(value: 'ANNUAL', child: Text('Annual')),
                  ],
                  onChanged: (v) { if (v != null) setS(() => cycle = v); },
                ),
                const SizedBox(height: 8),
                TextField(controller: seatsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seats Purchased')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.createSubscription({
                  'planId': planId,
                  'organizationName': orgCtrl.text.trim(),
                  'billingCycle': cycle,
                  'seatsPurchased': int.tryParse(seatsCtrl.text.trim()) ?? 25,
                  'paymentProvider': 'STRIPE',
                });
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Subscription & invoice created', ent.lastError);
              },
              child: const Text('Activate'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      orgCtrl.dispose();
      seatsCtrl.dispose();
    });
  }

  void _openMarkPaidDialog(String invoiceId) {
    final refCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record External Payment Reference'),
        content: TextField(
          controller: refCtrl,
          decoration: const InputDecoration(labelText: 'Gateway Transaction / Reference ID'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (refCtrl.text.trim().isEmpty) return;
              final ent = context.read<EnterpriseProvider>();
              final ok = await ent.markInvoicePaid(invoiceId, refCtrl.text.trim());
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              showEntSnack(context, ok, 'Invoice marked as PAID', ent.lastError);
            },
            child: const Text('Mark Paid'),
          ),
        ],
      ),
    ).whenComplete(() => refCtrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final usage = ent.seatUsage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'Plans, seat usage tracking, subscription lifecycle & invoice generation are live against PostgreSQL. '
              'Automated card charging via Stripe/Razorpay is PENDING EXTERNAL CONFIGURATION (no raw card data is ever stored).',
        ),
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'Seat Usage & License Summary',
          trailing: CustomButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            variant: CustomButtonVariant.outlined,
            onPressed: () => ent.loadBillingModule(),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _stat('Active Plan', '${usage?['planName'] ?? 'None'}'),
              _stat('Active Seats', '${usage?['activeSeats'] ?? 0}'),
              _stat('Inactive Seats', '${usage?['inactiveSeats'] ?? 0}'),
              _stat('Max Seats', '${usage?['maxSeats'] ?? 0}'),
              _stat('Utilization', '${usage?['seatUtilizationPercent'] ?? 0}%'),
              _stat('Active Offices', '${usage?['activeOffices'] ?? 0}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Subscription Plans (${ent.plans.length})',
          trailing: CustomButton(
            label: 'Create Plan',
            icon: Icons.add_card_rounded,
            onPressed: _openCreatePlanDialog,
          ),
          child: ent.plans.isEmpty
              ? const Text('No subscription plans configured yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.plans.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = ent.plans[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${p['name']} (${p['plan_code']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${p['currency']} ${p['monthly_price']}/mo • ${p['annual_price']}/yr • Max ${p['max_seats']} seats • Modules: ${p['modules_included']}'),
                      trailing: ElevatedButton(
                        onPressed: () => _openSubscribeDialog('${p['id']}', '${p['name']}'),
                        child: const Text('Subscribe'),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Active & Past Subscriptions (${ent.subscriptions.length})',
          child: ent.subscriptions.isEmpty
              ? const Text('No subscriptions recorded yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.subscriptions.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = ent.subscriptions[i];
                    final active = '${s['status']}' == 'ACTIVE';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['organization_name']} — ${s['plan_name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Cycle: ${s['billing_cycle']} • Seats: ${s['seats_used']}/${s['seats_purchased']} • Renewal: ${s['renewal_date']}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${s['status']}'),
                          OutlinedButton(
                            onPressed: () async {
                              final ok = await ent.renewSubscription('${s['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'Subscription renewed', ent.lastError);
                            },
                            child: const Text('Renew'),
                          ),
                          if (active)
                            OutlinedButton(
                              onPressed: () async {
                                final yes = await showConfirmDialog(
                                  context,
                                  title: 'Cancel Subscription',
                                  message: 'Cancel subscription for "${s['organization_name']}"?',
                                  confirmLabel: 'Cancel Sub',
                                );
                                if (!yes || !context.mounted) return;
                                final ok = await ent.cancelSubscription('${s['id']}', 'Admin cancelled');
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'Subscription cancelled', ent.lastError);
                              },
                              child: const Text('Cancel'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Billing Invoices (${ent.invoices.length})',
          child: ent.invoices.isEmpty
              ? const Text('No invoices generated yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.invoices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final inv = ent.invoices[i];
                    final pending = '${inv['status']}' != 'PAID';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${inv['invoice_number']} — ${inv['currency']} ${inv['amount']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${inv['organization_name']} • ${inv['billing_period']} • Ref: ${inv['payment_reference'] ?? 'Unpaid'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${inv['status']}'),
                          if (pending)
                            OutlinedButton(
                              onPressed: () => _openMarkPaidDialog('${inv['id']}'),
                              child: const Text('Mark Paid'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.darkBlue)),
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
