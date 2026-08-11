import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/expenditure_model.dart';
import '../../core/models/inventory_item_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/expenditure_provider.dart';
import '../../providers/inventory_provider.dart';
import '../kk_sheet.dart';

class DeductStockSheet extends ConsumerStatefulWidget {
  final InventoryItemModel? initialItem;
  const DeductStockSheet({super.key, this.initialItem});

  @override
  ConsumerState<DeductStockSheet> createState() => _DeductStockSheetState();
}

class _DeductStockSheetState extends ConsumerState<DeductStockSheet> {
  String? _itemId;
  final _qtyCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialItem != null) {
      _itemId = widget.initialItem!.id;
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_itemId == null) return;
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (qty <= 0) return;
    final item = ref.read(inventoryProvider).firstWhere((i) => i.id == _itemId);
    final reason = _reasonCtrl.text.trim();

    // Deduct locally for instant UI feedback, and via a 'removed' ledger
    // entry so the deduction actually reaches the server (see
    // record_feed_sheet.dart for why PUT alone can't carry it).
    await ref.read(inventoryProvider.notifier).deductStock(_itemId!, qty);
    await ref.read(expenditureProvider.notifier).add(ExpenditureModel(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          category: item.expenditureCategoryLabel,
          description: '${item.name} — ${qty.toStringAsFixed(qty % 1 == 0 ? 0 : 1)} ${item.unit} removed'
              '${reason.isNotEmpty ? ' ($reason)' : ''}',
          amount: 0,
          quantity: qty,
          date: DateTime.now(),
          itemId: item.id,
          itemName: item.name,
          appliesToInventory: true,
          action: 'removed',
          notes: reason.isEmpty ? null : reason,
        ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(inventoryProvider);
    if (_itemId == null && items.isNotEmpty) {
      _itemId = items.first.id;
    }

    final selected = items.where((i) => i.id == _itemId).isNotEmpty
        ? items.firstWhere((i) => i.id == _itemId)
        : null;

    return KkSheet(
      title: 'Record Usage / Deduct Stock',
      saveLabel: 'Deduct',
      onSave: _save,
      child: Column(
        children: [
          if (items.isEmpty)
            Container(
              padding: EdgeInsets.all(context.r(14)),
              margin: EdgeInsets.only(bottom: context.r(12)),
              decoration: BoxDecoration(
                color: AppColors.amberBg,
                border: Border.all(color: AppColors.amberBorder),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'No inventory items yet. Tap the "+" icon on the Inventory screen to add your first item.',
                style: TextStyle(fontSize: context.sp(12), color: AppColors.amber),
              ),
            ),
          KkField(
            label: 'Item',
            child: items.isEmpty
                ? const InputDecorator(
                    decoration: InputDecoration(),
                    child: Text('No items available', style: TextStyle(color: AppColors.n400)),
                  )
                : DropdownButtonFormField<String>(
                    value: _itemId,
                    decoration: const InputDecoration(),
                    isExpanded: true,
                    items: items
                        .map((i) => DropdownMenuItem(
                              value: i.id,
                              child: Row(
                                children: [
                                  Expanded(child: Text(i.name, overflow: TextOverflow.ellipsis)),
                                  Text(
                                    '${i.quantity.toStringAsFixed(i.quantity % 1 == 0 ? 0 : 1)} ${i.unit}',
                                    style: TextStyle(
                                      fontSize: context.sp(10),
                                      color: i.isOut ? AppColors.red : AppColors.n400,
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _itemId = v),
                  ),
          ),

          KkField(
            label: 'Quantity Used / Removed',
            child: TextFormField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 10',
                suffixText: selected?.unit ?? '',
                helperText: selected != null
                    ? 'Current stock: ${selected.quantity.toStringAsFixed(selected.quantity % 1 == 0 ? 0 : 1)} ${selected.unit}'
                    : null,
                helperStyle: TextStyle(
                  color: selected?.isOut == true ? AppColors.red : AppColors.n400,
                ),
              ),
            ),
          ),

          KkField(
            label: 'Reason (optional)',
            child: TextFormField(
              controller: _reasonCtrl,
              decoration: const InputDecoration(hintText: 'e.g. Fed to House A, Expired, Spillage'),
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
