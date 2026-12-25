import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/billing_demo_data.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/screens/enterprise/invoice_save_helper.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 7: Subscription, Licensing & Seat Billing UI.
/// Matches the OMS light card design system and supports PostgreSQL data,
/// clearly labeled Demo Preview data when empty, and provider-independent
/// server-verified Test Mode payment checkout.
class SubscriptionBillingView extends StatefulWidget {
  const SubscriptionBillingView({super.key});

  @override
  State<SubscriptionBillingView> createState() => _SubscriptionBillingViewState();
}

class _SubscriptionBillingViewState extends State<SubscriptionBillingView> {
  bool _showDemoWhenEmpty = true;
  String _subscriptionFilter = 'ALL';
  int _billingTab = 0; // 0 = Invoices, 1 = Payment History

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadBillingModule();
    });
  }

  bool _isDemo(Map<String, dynamic> row) => row['is_demo'] == true;

  String _fmtDate(dynamic raw) {
    if (raw == null) return '-';
    final s = '$raw';
    if (s.isEmpty || s == 'null') return '-';
    return s.length > 10 ? s.substring(0, 10) : s;
  }

  String _fmtMoney(dynamic currency, dynamic amount) {
    final cur = (currency == null || '$currency'.isEmpty) ? 'INR' : '$currency';
    final numVal = num.tryParse('$amount') ?? 0;
    return '$cur ${numVal.toStringAsFixed(2)}';
  }

  // ==================== PLAN FORM (CREATE / EDIT) ====================

  void _openPlanFormDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?['plan_code']?.toString() ?? '');
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final monthlyCtrl = TextEditingController(text: existing?['monthly_price']?.toString() ?? '2499');
    final annualCtrl = TextEditingController(text: existing?['annual_price']?.toString() ?? '24990');
    final seatsCtrl = TextEditingController(text: existing?['max_seats']?.toString() ?? '50');
    final officesCtrl = TextEditingController(text: existing?['max_offices']?.toString() ?? '5');
    final durationCtrl = TextEditingController(text: existing?['duration_days']?.toString() ?? '30');
    final featuresCtrl = TextEditingController(text: existing?['features']?.toString() ?? '');
    final modsCtrl = TextEditingController(text: existing?['modules_included']?.toString() ?? '01-50');
    bool isActive = existing == null ? true : existing['is_active'] != false;
    bool submitting = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isEdit ? 'Edit Subscription Plan' : 'Create Subscription Plan'),
          content: SizedBox(
            width: 500,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isEdit) ...[
                      TextFormField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Plan Code *',
                          hintText: 'e.g. PRO_50',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Plan code is required';
                          if (v.trim().length < 2) return 'Enter at least 2 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Plan Name *',
                        hintText: 'e.g. Professional',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Plan name is required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Plan Description',
                        hintText: 'Brief summary of who this plan is built for',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: monthlyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Monthly Price (INR) *'),
                            validator: (v) {
                              final parsed = double.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 0) return 'Enter valid amount >= 0';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: annualCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Yearly Price (INR) *'),
                            validator: (v) {
                              final parsed = double.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 0) return 'Enter valid amount >= 0';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: seatsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Maximum Seats *'),
                            validator: (v) {
                              final parsed = int.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 1) return 'Must be >= 1';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: officesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Max Offices *'),
                            validator: (v) {
                              final parsed = int.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 1) return 'Must be >= 1';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: durationCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Duration (days) *'),
                            validator: (v) {
                              final parsed = int.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed < 1) return 'Must be >= 1';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: featuresCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Features (comma-separated)',
                        hintText: 'Attendance, Payroll, SSO, Priority Support',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: modsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Modules Included',
                        hintText: 'e.g. 01-15 or 01-50',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Plan Status (Active)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(isActive ? 'Available for new subscriptions' : 'Hidden from active checkout'),
                      value: isActive,
                      onChanged: (v) => setS(() => isActive = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setS(() => submitting = true);
                      final ent = context.read<EnterpriseProvider>();
                      final payload = {
                        if (!isEdit) 'planCode': codeCtrl.text.trim(),
                        'name': nameCtrl.text.trim(),
                        'description': descCtrl.text.trim(),
                        'monthlyPrice': double.parse(monthlyCtrl.text.trim()),
                        'annualPrice': double.parse(annualCtrl.text.trim()),
                        'currency': 'INR',
                        'maxSeats': int.parse(seatsCtrl.text.trim()),
                        'maxOffices': int.parse(officesCtrl.text.trim()),
                        'durationDays': int.parse(durationCtrl.text.trim()),
                        'features': featuresCtrl.text.trim(),
                        'modulesIncluded': modsCtrl.text.trim().isEmpty ? '01-15' : modsCtrl.text.trim(),
                        'active': isActive,
                      };
                      final ok = isEdit
                          ? await ent.updatePlan('${existing['id']}', payload)
                          : await ent.createPlan(payload);
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      showEntSnack(context, ok, isEdit ? 'Plan updated' : 'Plan created', ent.lastError);
                    },
              child: Text(submitting ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      codeCtrl.dispose();
      nameCtrl.dispose();
      descCtrl.dispose();
      monthlyCtrl.dispose();
      annualCtrl.dispose();
      seatsCtrl.dispose();
      officesCtrl.dispose();
      durationCtrl.dispose();
      featuresCtrl.dispose();
      modsCtrl.dispose();
    });
  }

  void _openViewPlanDialog(Map<String, dynamic> p) {
    final featuresRaw = '${p['features'] ?? ''}';
    final features = featuresRaw
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Expanded(child: Text('${p['name']} Plan')),
            if (_isDemo(p)) const StatusChip(label: 'DEMO PREVIEW'),
            if (!_isDemo(p)) StatusChip(label: p['is_active'] == false ? 'INACTIVE' : 'ACTIVE'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p['image_url'] != null && '${p['image_url']}'.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      '${p['image_url']}',
                      height: 110,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  '${p['description'] ?? 'No description provided.'}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                _detailRow('Plan Code', '${p['plan_code']}'),
                _detailRow('Monthly Price', _fmtMoney(p['currency'], p['monthly_price'])),
                _detailRow('Yearly Price', _fmtMoney(p['currency'], p['annual_price'])),
                _detailRow('Max Seats', '${p['max_seats']}'),
                _detailRow('Max Offices', '${p['max_offices'] ?? 1}'),
                _detailRow('Duration', '${p['duration_days'] ?? 30} days'),
                _detailRow('Modules', '${p['modules_included'] ?? '01-15'}'),
                const SizedBox(height: 10),
                const Text('Features', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                if (features.isEmpty)
                  const Text('No features listed.', style: TextStyle(color: AppColors.textMuted, fontSize: 12.5))
                else
                  ...features.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.successGreen),
                          const SizedBox(width: 6),
                          Expanded(child: Text(f, style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _uploadPlanImage(Map<String, dynamic> plan) async {
    final picked = await pickSingleFilePayload(isImage: true);
    if (picked == null || !mounted) return;
    final ent = context.read<EnterpriseProvider>();
    final ok = await ent.uploadPlanImage('${plan['id']}', picked.bytes, picked.name);
    if (!mounted) return;
    showEntSnack(context, ok, 'Plan image uploaded via Cloudinary (complex_innovators)', ent.lastError);
  }

  // ==================== SUBSCRIBE & PAYMENT CHECKOUT ====================

  void _openSubscribeDialog(Map<String, dynamic> plan) {
    if (_isDemo(plan)) {
      showEntSnack(
        context,
        false,
        '',
        'This is a Demo Preview plan. Create a real plan in PostgreSQL to test subscriptions and checkout.',
      );
      return;
    }

    final orgCtrl = TextEditingController(text: 'OMS Enterprise');
    final seatsCtrl = TextEditingController(text: '${plan['max_seats'] ?? 25}');
    String cycle = 'MONTHLY';
    final maxSeats = int.tryParse('${plan['max_seats']}') ?? 25;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final price = cycle == 'ANNUAL' ? plan['annual_price'] : plan['monthly_price'];
          return AlertDialog(
            title: Text('Subscribe — ${plan['name']}'),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: orgCtrl,
                      decoration: const InputDecoration(labelText: 'Organization Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Organization name required' : null,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: cycle,
                      decoration: const InputDecoration(labelText: 'Billing Cycle'),
                      items: const [
                        DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')),
                        DropdownMenuItem(value: 'ANNUAL', child: Text('Yearly / Annual')),
                      ],
                      onChanged: (v) {
                        if (v != null) setS(() => cycle = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: seatsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Seats Purchased (max $maxSeats) *'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1) return 'Must be >= 1';
                        if (n > maxSeats) return 'Cannot exceed plan max ($maxSeats)';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Payable Amount: ${_fmtMoney(plan['currency'], price)}\n'
                        'Paid plans stay PENDING_PAYMENT until verified by the backend payment gateway.',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.darkBlue, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final ent = context.read<EnterpriseProvider>();
                  final created = await ent.createSubscription({
                    'planId': '${plan['id']}',
                    'organizationName': orgCtrl.text.trim(),
                    'billingCycle': cycle,
                    'seatsPurchased': int.parse(seatsCtrl.text.trim()),
                  });
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  if (!mounted) return;
                  if (created == null) {
                    showEntSnack(context, false, '', ent.lastError);
                    return;
                  }
                  final payable = num.tryParse('${created['payableAmount']}') ?? 0;
                  if (payable <= 0) {
                    showEntSnack(context, true, 'Free subscription activated!', null);
                  } else {
                    showEntSnack(context, true, 'Subscription created. Opening checkout...', null);
                    await _initiateGatewayCheckout(
                      subscriptionId: '${created['id']}',
                      invoiceId: created['pendingInvoiceId']?.toString(),
                    );
                  }
                },
                child: const Text('Continue'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      orgCtrl.dispose();
      seatsCtrl.dispose();
    });
  }

  Future<void> _initiateGatewayCheckout({String? subscriptionId, String? invoiceId}) async {
    final ent = context.read<EnterpriseProvider>();
    final order = await ent.createPaymentOrder(
      subscriptionId: subscriptionId,
      invoiceId: invoiceId,
      idempotencyKey: 'ord_${subscriptionId ?? ''}_${invoiceId ?? ''}_${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
    );
    if (!mounted) return;
    if (order == null) {
      showEntSnack(context, false, '', ent.lastError);
      return;
    }

    final paymentIdCtrl = TextEditingController();
    final signatureCtrl = TextEditingController();
    final methodCtrl = TextEditingController(text: '${order['provider']} Test Checkout');
    bool busy = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.lock_rounded, color: AppColors.primaryBlue, size: 22),
              const SizedBox(width: 8),
              const Expanded(child: Text('Payment Gateway Checkout')),
              if (order['testMode'] == true) const StatusChip(label: 'TEST MODE'),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _detailRow('Provider', '${order['provider']}'),
                        _detailRow('Order ID', '${order['orderId']}'),
                        _detailRow('Organization', '${order['organizationName'] ?? '-'}'),
                        _detailRow('Plan', '${order['planName'] ?? '-'}'),
                        _detailRow('Amount', _fmtMoney(order['currency'], order['amount'])),
                        _detailRow('Public Key', '${order['publicKey'] ?? 'Not configured'}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Server-side verification required: No secret key is exposed to the frontend. '
                    'Enter the payment ID and HMAC signature returned by the Test Mode checkout to verify.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: paymentIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Gateway Payment ID',
                      hintText: 'e.g. pay_TestXXXXXXXX',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: signatureCtrl,
                    decoration: const InputDecoration(
                      labelText: 'HMAC Signature',
                      hintText: 'Signature returned by gateway checkout',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: methodCtrl,
                    decoration: const InputDecoration(labelText: 'Payment Method Label'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      setS(() => busy = true);
                      final ok = await ent.recordPaymentFailure(
                        orderId: '${order['orderId']}',
                        failureCode: 'USER_CANCELLED',
                        failureReason: 'Admin cancelled checkout',
                        cancelled: true,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      showEntSnack(context, ok, 'Payment cancellation recorded', ent.lastError);
                    },
              child: const Text('Cancel Payment'),
            ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      setS(() => busy = true);
                      final ok = await ent.recordPaymentFailure(
                        orderId: '${order['orderId']}',
                        paymentId: paymentIdCtrl.text.trim(),
                        failureCode: 'TEST_FAILED',
                        failureReason: 'Payment declined in Test Mode',
                        cancelled: false,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      showEntSnack(context, ok, 'Payment failure recorded', ent.lastError);
                    },
              child: const Text('Simulate Failure'),
            ),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (paymentIdCtrl.text.trim().isEmpty || signatureCtrl.text.trim().isEmpty) {
                        showEntSnack(context, false, '', 'Enter both Payment ID and Signature to verify.');
                        return;
                      }
                      setS(() => busy = true);
                      final ok = await ent.verifyPayment(
                        orderId: '${order['orderId']}',
                        paymentId: paymentIdCtrl.text.trim(),
                        signature: signatureCtrl.text.trim(),
                        paymentMethod: methodCtrl.text.trim(),
                      );
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.of(ctx).pop();
                      } else {
                        setS(() => busy = false);
                      }
                      if (!mounted) return;
                      showEntSnack(
                        context,
                        ok,
                        'Payment verified! Subscription activated & invoice marked PAID.',
                        ent.lastError,
                      );
                    },
              child: Text(busy ? 'Verifying...' : 'Verify & Activate'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      paymentIdCtrl.dispose();
      signatureCtrl.dispose();
      methodCtrl.dispose();
    });
  }

  // ==================== INVOICE VIEW / PDF / MARK PAID ====================

  void _openInvoiceViewDialog(Map<String, dynamic> inv) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Expanded(child: Text('Invoice ${inv['invoice_number']}')),
            StatusChip(label: '${inv['status']}'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isDemo(inv))
                const ExternalConfigBanner(
                  message: 'DEMO PREVIEW invoice — not stored in PostgreSQL and not a real payment.',
                ),
              _detailRow('Organization', '${inv['organization_name'] ?? '-'}'),
              _detailRow('Plan', '${inv['plan_name'] ?? '-'}'),
              _detailRow('Billing Period', '${inv['billing_period'] ?? '-'}'),
              _detailRow('Issued Date', _fmtDate(inv['issued_at'])),
              _detailRow('Due Date', _fmtDate(inv['due_date'])),
              _detailRow('Paid Date', _fmtDate(inv['paid_at'])),
              _detailRow('Amount', _fmtMoney(inv['currency'], inv['amount'])),
              _detailRow('Method', '${inv['payment_method_label'] ?? '-'}'),
              _detailRow('Reference', '${inv['payment_reference'] ?? 'Unpaid'}'),
              if (inv['notes'] != null && '${inv['notes']}'.isNotEmpty)
                _detailRow('Notes', '${inv['notes']}'),
            ],
          ),
        ),
        actions: [
          if (!_isDemo(inv))
            OutlinedButton.icon(
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text('Download PDF'),
              onPressed: () => _downloadInvoicePdf(inv),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _downloadInvoicePdf(Map<String, dynamic> inv) async {
    if (_isDemo(inv)) {
      showEntSnack(context, false, '', 'PDF download is available for real PostgreSQL invoices.');
      return;
    }
    final ent = context.read<EnterpriseProvider>();
    final bytes = await ent.fetchInvoicePdfBytes('${inv['id']}');
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      showEntSnack(context, false, '', ent.lastError ?? 'Failed to download invoice PDF');
      return;
    }
    final fileName = '${inv['invoice_number'] ?? inv['id']}.pdf';
    final savedPath = await saveInvoicePdfBytes(Uint8List.fromList(bytes), fileName);
    if (!mounted) return;
    showEntSnack(
      context,
      true,
      savedPath != null
          ? 'Invoice PDF saved to: $savedPath'
          : 'Invoice PDF fetched (${bytes.length} bytes). Use desktop download to save locally.',
      null,
    );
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

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final usingDemoPlans = ent.plans.isEmpty && _showDemoWhenEmpty;
    final usingDemoSubs = ent.subscriptions.isEmpty && _showDemoWhenEmpty;
    final usingDemoInvoices = ent.invoices.isEmpty && _showDemoWhenEmpty;
    final usingDemoPayments = ent.payments.isEmpty && _showDemoWhenEmpty;
    final anyDemo = usingDemoPlans || usingDemoSubs || usingDemoInvoices;

    final displayUsage = (ent.seatUsage == null || (ent.subscriptions.isEmpty && _showDemoWhenEmpty))
        ? (usingDemoSubs ? BillingDemoData.seatUsage : ent.seatUsage)
        : ent.seatUsage;

    final displayPlans = usingDemoPlans ? BillingDemoData.plans : ent.plans;
    final rawSubs = usingDemoSubs ? BillingDemoData.subscriptions : ent.subscriptions;
    final displaySubs = _subscriptionFilter == 'ALL'
        ? rawSubs
        : rawSubs.where((s) => '${s['status']}'.toUpperCase() == _subscriptionFilter).toList();
    final displayInvoices = usingDemoInvoices ? BillingDemoData.invoices : ent.invoices;
    final displayPayments = usingDemoPayments ? BillingDemoData.payments : ent.payments;

    final gwCfg = ent.paymentConfig;
    final gwProvider = '${gwCfg?['provider'] ?? displayUsage?['paymentGatewayProvider'] ?? 'RAZORPAY'}';
    final gwConfigured = gwCfg?['configured'] == true;
    final gwMode = gwCfg?['testMode'] == false ? 'LIVE' : 'TEST';

    final utilPercent = double.tryParse('${displayUsage?['seatUtilizationPercent'] ?? 0}') ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Gateway + Demo Preview Status Banner
        if (anyDemo)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.visibility_outlined, color: AppColors.primaryBlue, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Showing DEMO PREVIEW data because the PostgreSQL database has no billing records yet. '
                    'Demo items are never saved to PostgreSQL and are never real payments.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _showDemoWhenEmpty = false),
                  child: const Text('Show Empty State'),
                ),
              ],
            ),
          )
        else if (ent.plans.isEmpty && ent.subscriptions.isEmpty && ent.invoices.isEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.visibility_rounded, size: 17),
              label: const Text('Enable Demo Preview Data'),
              onPressed: () => setState(() => _showDemoWhenEmpty = true),
            ),
          ),

        ExternalConfigBanner(
          message: gwConfigured
              ? 'Payment Gateway: $gwProvider ($gwMode MODE READY). Keys are loaded strictly from backend environment variables.'
              : 'Payment Gateway: $gwProvider ($gwMode MODE) — PENDING EXTERNAL CONFIG. Set RAZORPAY_KEY_ID & RAZORPAY_KEY_SECRET in backend env to enable live test orders.',
        ),

        if (ent.isLoading) const LinearProgressIndicator(),
        if (ent.lastError != null && !ent.isLoading)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              ent.lastError!,
              style: const TextStyle(color: AppColors.dangerRed, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        const SizedBox(height: 6),

        // A. Seat Usage & License Summary
        EnterpriseCard(
          title: 'Seat Usage & License Summary',
          subtitle: usingDemoSubs ? 'Preview metrics — live counts appear once a subscription is active' : 'Live PostgreSQL license utilization',
          trailing: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(label: '$gwProvider $gwMode'),
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadBillingModule(),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 12,
                children: [
                  _stat('Active Plan', '${displayUsage?['planName'] ?? 'No Active Plan'}', Icons.workspace_premium_rounded),
                  _stat('Active Seats', '${displayUsage?['activeSeats'] ?? 0}', Icons.people_alt_rounded),
                  _stat('Inactive Seats', '${displayUsage?['inactiveSeats'] ?? 0}', Icons.person_off_rounded),
                  _stat('Maximum Seats', '${displayUsage?['maxSeats'] ?? 0}', Icons.event_seat_rounded),
                  _stat('Seat Utilization', '${utilPercent.toStringAsFixed(utilPercent % 1 == 0 ? 0 : 1)}%', Icons.pie_chart_rounded),
                  _stat('Active Offices', '${displayUsage?['activeOffices'] ?? 0}', Icons.business_rounded),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text('Utilization Progress', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  const Spacer(),
                  Text(
                    '${utilPercent.toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.darkBlue),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (utilPercent / 100.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: AppColors.divider,
                  color: utilPercent >= 90
                      ? AppColors.dangerRed
                      : utilPercent >= 75
                          ? AppColors.warningAmber
                          : AppColors.successGreen,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // B. Subscription Plans
        EnterpriseCard(
          title: 'Subscription Plans (${displayPlans.length})',
          subtitle: usingDemoPlans ? 'Showing DEMO PREVIEW plans — click Create Plan to add real plans to PostgreSQL' : 'Manage pricing tiers, seat limits & plan status',
          trailing: CustomButton(
            label: 'Create Plan',
            icon: Icons.add_card_rounded,
            onPressed: () => _openPlanFormDialog(),
          ),
          child: displayPlans.isEmpty
              ? const Text('No subscription plans configured yet. Click "Create Plan" to add one.',
                  style: TextStyle(color: AppColors.textSecondary))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final crossCount = constraints.maxWidth >= 1000
                        ? 4
                        : constraints.maxWidth >= 680
                            ? 2
                            : 1;
                    final cardWidth = (constraints.maxWidth - (12 * (crossCount - 1))) / crossCount;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: displayPlans
                          .map((p) => SizedBox(
                                width: cardWidth,
                                child: _buildPlanCard(p, ent),
                              ))
                          .toList(),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),

        // D. Active & Past Subscriptions
        EnterpriseCard(
          title: 'Active & Past Subscriptions (${displaySubs.length})',
          trailing: Wrap(
            spacing: 6,
            children: ['ALL', 'ACTIVE', 'PENDING_PAYMENT', 'EXPIRED', 'CANCELLED'].map((status) {
              final selected = _subscriptionFilter == status;
              return ChoiceChip(
                label: Text(status.replaceAll('_', ' '), style: const TextStyle(fontSize: 11)),
                selected: selected,
                onSelected: (_) => setState(() => _subscriptionFilter = status),
              );
            }).toList(),
          ),
          child: displaySubs.isEmpty
              ? const Text('No subscriptions recorded yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: displaySubs.length,
                  separatorBuilder: (_, __) => const Divider(height: 16),
                  itemBuilder: (_, i) {
                    final s = displaySubs[i];
                    final isDemo = _isDemo(s);
                    final status = '${s['status']}'.toUpperCase();
                    final canPay = !isDemo && (status == 'PENDING_PAYMENT' || status == 'PENDING');
                    final canCancel = !isDemo && (status == 'ACTIVE' || status == 'PENDING_PAYMENT');
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${s['organization_name']} — ${s['plan_name']}',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.textPrimary),
                                  ),
                                  StatusChip(label: status),
                                  if (isDemo) const StatusChip(label: 'DEMO PREVIEW'),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Cycle: ${s['billing_cycle']} • Seats: ${s['seats_used'] ?? 0}/${s['seats_purchased'] ?? 0} • '
                                'Payment: ${s['payment_status'] ?? 'PENDING'}',
                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Start: ${_fmtDate(s['start_date'])} • Expiry: ${_fmtDate(s['expiry_date'] ?? s['renewal_date'])} • Renewal: ${_fmtDate(s['renewal_date'])}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!isDemo)
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (canPay)
                                ElevatedButton(
                                  onPressed: () => _initiateGatewayCheckout(subscriptionId: '${s['id']}'),
                                  child: const Text('Pay Now'),
                                ),
                              OutlinedButton(
                                onPressed: () async {
                                  final ok = await ent.renewSubscription('${s['id']}');
                                  if (!context.mounted) return;
                                  showEntSnack(context, ok, 'Renewal initiated (awaiting payment verification if paid)', ent.lastError);
                                },
                                child: const Text('Renew'),
                              ),
                              if (canCancel)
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
                      ],
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),

        // E. Billing Invoices & Payment History
        EnterpriseCard(
          title: _billingTab == 0
              ? 'Billing Invoices (${displayInvoices.length})'
              : 'Payment History (${displayPayments.length})',
          trailing: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Invoices'), icon: Icon(Icons.receipt_long_rounded, size: 16)),
              ButtonSegment(value: 1, label: Text('Payments'), icon: Icon(Icons.history_rounded, size: 16)),
            ],
            selected: {_billingTab},
            onSelectionChanged: (sel) => setState(() => _billingTab = sel.first),
          ),
          child: _billingTab == 0
              ? _buildInvoicesSection(displayInvoices, ent)
              : _buildPaymentsSection(displayPayments),
        ),
      ],
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> p, EnterpriseProvider ent) {
    final isDemo = _isDemo(p);
    final isActive = p['is_active'] != false;
    final features = '${p['features'] ?? ''}'
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(4)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isActive ? AppColors.background : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDemo ? AppColors.primaryBlue.withValues(alpha: 0.35) : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${p['name']}',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.darkBlue),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(label: isDemo ? 'DEMO' : (isActive ? 'ACTIVE' : 'INACTIVE')),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${p['description'] ?? 'Modules: ${p['modules_included'] ?? '01-15'}'}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            '${_fmtMoney(p['currency'], p['monthly_price'])} / mo',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          Text(
            '${_fmtMoney(p['currency'], p['annual_price'])} / yr • ${p['duration_days'] ?? 30} days',
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            'Max ${p['max_seats']} seats • ${p['max_offices'] ?? 1} office(s)',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
          ),
          if (features.isNotEmpty) ...[
            const Divider(height: 16),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_rounded, size: 14, color: AppColors.successGreen),
                    const SizedBox(width: 4),
                    Expanded(child: Text(f, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isActive ? () => _openSubscribeDialog(p) : null,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
              child: Text(isDemo ? 'Preview Only' : 'Subscribe & Pay', style: const TextStyle(fontSize: 13)),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 2,
            children: [
              IconButton(
                tooltip: 'View Plan',
                icon: const Icon(Icons.visibility_outlined, size: 18),
                onPressed: () => _openViewPlanDialog(p),
              ),
              if (!isDemo) ...[
                IconButton(
                  tooltip: 'Edit Plan',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _openPlanFormDialog(existing: p),
                ),
                IconButton(
                  tooltip: isActive ? 'Deactivate Plan' : 'Activate Plan',
                  icon: Icon(
                    isActive ? Icons.toggle_on_rounded : Icons.toggle_off_outlined,
                    size: 20,
                    color: isActive ? AppColors.successGreen : AppColors.textMuted,
                  ),
                  onPressed: () async {
                    final ok = await ent.setPlanActive('${p['id']}', !isActive);
                    if (!mounted) return;
                    showEntSnack(context, ok, isActive ? 'Plan deactivated' : 'Plan activated', ent.lastError);
                  },
                ),
                IconButton(
                  tooltip: 'Upload Plan Image (Cloudinary)',
                  icon: const Icon(Icons.image_outlined, size: 18),
                  onPressed: () => _uploadPlanImage(p),
                ),
                IconButton(
                  tooltip: 'Delete Plan',
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.dangerRed),
                  onPressed: () async {
                    final yes = await showConfirmDialog(
                      context,
                      title: 'Delete Plan',
                      message: 'Delete subscription plan "${p['name']}" permanently?',
                      confirmLabel: 'Delete',
                    );
                    if (!yes || !mounted) return;
                    final ok = await ent.deletePlan('${p['id']}');
                    if (!mounted) return;
                    showEntSnack(context, ok, 'Plan deleted', ent.lastError);
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInvoicesSection(List<Map<String, dynamic>> displayInvoices, EnterpriseProvider ent) {
    if (displayInvoices.isEmpty) {
      return const Text('No invoices generated yet.', style: TextStyle(color: AppColors.textSecondary));
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: displayInvoices.length,
      separatorBuilder: (_, __) => const Divider(height: 16),
      itemBuilder: (_, i) {
        final inv = displayInvoices[i];
        final isDemo = _isDemo(inv);
        final status = '${inv['status']}'.toUpperCase();
        final unpaid = status != 'PAID' && status != 'DEMO_PAID';
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${inv['invoice_number']} — ${_fmtMoney(inv['currency'], inv['amount'])}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      StatusChip(label: status),
                      if (isDemo) const StatusChip(label: 'DEMO'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${inv['organization_name'] ?? '-'} • Plan: ${inv['plan_name'] ?? '-'} • Ref: ${inv['payment_reference'] ?? 'Unpaid'}',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  Text(
                    'Issued: ${_fmtDate(inv['issued_at'])} • Due: ${_fmtDate(inv['due_date'])}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  onPressed: () => _openInvoiceViewDialog(inv),
                  child: const Text('View'),
                ),
                if (!isDemo)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('PDF'),
                    onPressed: () => _downloadInvoicePdf(inv),
                  ),
                if (!isDemo && unpaid) ...[
                  ElevatedButton(
                    onPressed: () => _initiateGatewayCheckout(invoiceId: '${inv['id']}'),
                    child: const Text('Pay'),
                  ),
                  OutlinedButton(
                    onPressed: () => _openMarkPaidDialog('${inv['id']}'),
                    child: const Text('Mark Paid'),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildPaymentsSection(List<Map<String, dynamic>> displayPayments) {
    if (displayPayments.isEmpty) {
      return const Text('No payment transactions recorded yet.', style: TextStyle(color: AppColors.textSecondary));
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: displayPayments.length,
      separatorBuilder: (_, __) => const Divider(height: 16),
      itemBuilder: (_, i) {
        final tx = displayPayments[i];
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${tx['provider']} • ${_fmtMoney(tx['currency'], tx['amount'])}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      StatusChip(label: '${tx['status']}'),
                      if (tx['verified'] == true) const StatusChip(label: 'VERIFIED'),
                      if (_isDemo(tx)) const StatusChip(label: 'DEMO'),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Order: ${tx['provider_order_id']} • Payment: ${tx['provider_payment_id'] ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  if (tx['failure_reason'] != null && '${tx['failure_reason']}'.isNotEmpty)
                    Text(
                      'Reason: ${tx['failure_reason']}',
                      style: const TextStyle(fontSize: 12, color: AppColors.dangerRed),
                    ),
                ],
              ),
            ),
            Text(_fmtDate(tx['created_at']), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        );
      },
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Container(
      constraints: const BoxConstraints(minWidth: 155),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: AppColors.primaryBlue),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.darkBlue),
              ),
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
