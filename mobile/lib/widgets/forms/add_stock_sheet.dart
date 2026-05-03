import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/inventory_provider.dart';
import '../kk_sheet.dart';

class AddStockSheet extends ConsumerStatefulWidget {
  final String? initialItemId;
  const AddStockSheet({super.key, this.initialItemId});

  @override
  ConsumerState<AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends ConsumerState<AddStockSheet> {
  String? _itemId;
  final _qtyCtrl = TextEditingController();
  final _costCtrl = TextEditingController();

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_itemId == null) return;
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (qty <= 0) return;
    await ref.read(inventoryProvider.notifier).addStock(_itemId!, qty);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(inventoryProvider);
    if (_itemId == null) {
      _itemId = widget.initialItemId ?? (items.isNotEmpty ? items.first.id : null);
    }
    final selected = items.where((i) => i.id == _itemId).isNotEmpty
        ? items.firstWhere((i) => i.id == _itemId)
        : null;

    return KkSheet(
      title: 'Add Stock',
      saveLabel: 'Add to Inventory',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Item',
            child: DropdownButtonFormField<String>(
              value: _itemId,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: items
                  .map((i) => DropdownMenuItem(value: i.id, child: Text(i.name, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() => _itemId = v),
            ),
          ),
          KkField(
            label: 'Quantity Added',
            child: TextFormField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 100',
                suffixText: selected?.unit ?? '',
              ),
            ),
          ),
          KkField(
            label: 'Cost in TZS (optional)',
            child: TextFormField(
              controller: _costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Total cost'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
