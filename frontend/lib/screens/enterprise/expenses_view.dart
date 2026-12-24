import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 10: Employee Expense & Reimbursement UI.
class ExpensesView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const ExpensesView({super.key, required this.isAdmin, this.officeId});

  @override
  State<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<ExpensesView> {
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
        .loadExpenses(officeId: widget.officeId, all: widget.isAdmin);
  }

  void _openSubmitDialog() {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final receiptCtrl = TextEditingController();
    String category = 'Travel';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Submit Expense Claim'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'Travel', child: Text('Travel')),
                    DropdownMenuItem(value: 'Meals', child: Text('Meals')),
                    DropdownMenuItem(value: 'Equipment', child: Text('Equipment')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setS(() => category = v ?? 'Travel'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (INR)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: receiptCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Receipt URL (optional)'),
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
                final amt = double.tryParse(amtCtrl.text) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                final p = context.read<FinanceOpsProvider>();
                final ok = await p.submitExpense({
                  'officeId': _officeId,
                  'category': category,
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'amount': amt,
                  'currency': 'INR',
                  'expenseDate':
                      DateTime.now().toIso8601String().substring(0, 10),
                  if (receiptCtrl.text.trim().isNotEmpty)
                    'receiptUrl': receiptCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Expense claim submitted'
                      : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FinanceOpsProvider>();
    final sum = p.expenseSummary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        if (sum != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                MetricTile(
                    label: 'Total Claims',
                    value: '${sum['total_claims'] ?? 0}',
                    icon: Icons.receipt_long_outlined),
                MetricTile(
                    label: 'Pending Amount',
                    value: '${sum['pending_amount'] ?? 0}',
                    icon: Icons.hourglass_top_rounded),
                MetricTile(
                    label: 'Reimbursed',
                    value: '${sum['reimbursed_amount'] ?? 0}',
                    icon: Icons.payments_outlined),
              ],
            ),
          ),
        EnterpriseCard(
          title: 'Expense Claims & Reimbursements',
          subtitle: 'Submit claims, attach receipts & process reimbursements',
          trailing: CustomButton(
            label: 'New Expense',
            icon: Icons.add,
            onPressed: _openSubmitDialog,
          ),
          child: p.expenses.isEmpty
              ? const Text('No expense claims found.')
              : Column(
                  children: p.expenses.map((ex) {
                    final id = '${ex['id']}';
                    final status = '${ex['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${ex['title']} • ${ex['currency']} ${ex['amount']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${ex['category']} • ${ex['expense_date']} • ${ex['description'] ?? ''}'),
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
                                if (await p.reviewExpense(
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
                                if (await p.reviewExpense(
                                    id, 'Rejected', 'Rejected')) {
                                  _load();
                                }
                              },
                            ),
                          ],
                          if (widget.isAdmin && status == 'Approved')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.reviewExpense(
                                    id, 'Reimbursed', 'Settled',
                                    paymentReference:
                                        'TXN-${DateTime.now().millisecondsSinceEpoch}')) {
                                  _load();
                                }
                              },
                              child: const Text('Reimburse'),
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
