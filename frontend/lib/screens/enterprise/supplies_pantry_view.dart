import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 15: Office Stationery & Pantry Supplies UI.
class SuppliesPantryView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const SuppliesPantryView({super.key, required this.isAdmin, this.officeId});

  @override
  State<SuppliesPantryView> createState() => _SuppliesPantryViewState();
}

class _SuppliesPantryViewState extends State<SuppliesPantryView> {
  bool _lowStockOnly = false;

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
        .loadSupplies(officeId: widget.officeId, lowStockOnly: _lowStockOnly);
  }

  void _openCreateSupplyDialog() {
    final skuCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '50');
    final reorderCtrl = TextEditingController(text: '10');
    String cat = 'Stationery';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Stationery / Pantry Item'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: skuCtrl,
                    decoration: const InputDecoration(labelText: 'SKU')),
                const SizedBox(height: 10),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Item Name')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cat,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Stationery', child: Text('Stationery')),
                    DropdownMenuItem(value: 'Pantry', child: Text('Pantry')),
                  ],
                  onChanged: (v) => setS(() => cat = v ?? 'Stationery'),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Initial Stock')),
                const SizedBox(height: 10),
                TextField(
                    controller: reorderCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Reorder Level')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (skuCtrl.text.trim().isEmpty ||
                    nameCtrl.text.trim().isEmpty) {
                  return;
                }
                final p = context.read<FinanceOpsProvider>();
                final ok = await p.createSupplyItem({
                  'officeId': _officeId,
                  'sku': skuCtrl.text.trim(),
                  'name': nameCtrl.text.trim(),
                  'category': cat,
                  'unit': 'pcs',
                  'quantityInStock': int.tryParse(qtyCtrl.text) ?? 0,
                  'reorderLevel': int.tryParse(reorderCtrl.text) ?? 10,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content:
                      Text(ok ? 'Supply item added' : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Save'),
            ),
          ],
        ),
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
          title: 'Office Stationery & Pantry Inventory',
          subtitle: 'Stock levels, reorder alerts, employee requests & restocking',
          trailing: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: const Text('Low Stock Only'),
                selected: _lowStockOnly,
                onSelected: (v) {
                  setState(() => _lowStockOnly = v);
                  _load();
                },
              ),
              if (widget.isAdmin)
                CustomButton(
                  label: 'Add Item',
                  icon: Icons.add,
                  onPressed: _openCreateSupplyDialog,
                ),
            ],
          ),
          child: p.supplies.isEmpty
              ? const Text('No supply items found.')
              : Column(
                  children: p.supplies.map((s) {
                    final qty = (s['quantity_in_stock'] as num?)?.toInt() ?? 0;
                    final reorder = (s['reorder_level'] as num?)?.toInt() ?? 0;
                    final low = qty <= reorder;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['sku']} • ${s['name']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${s['category']} • Stock: $qty ${s['unit'] ?? ''} (Reorder at $reorder)'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: low ? 'LOW STOCK' : 'IN STOCK'),
                          OutlinedButton(
                            onPressed: () async {
                              if (await p.requestSupply(
                                  '${s['id']}', 1, 'Desk / Pantry need')) {
                                _load();
                              }
                            },
                            child: const Text('Request 1'),
                          ),
                          if (widget.isAdmin)
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.restockSupply(
                                    '${s['id']}', 20, 'Monthly restock')) {
                                  _load();
                                }
                              },
                              child: const Text('+20 Restock'),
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
