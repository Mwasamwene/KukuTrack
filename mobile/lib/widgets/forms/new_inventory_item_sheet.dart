import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/inventory_item_model.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

class NewInventoryItemSheet extends ConsumerStatefulWidget {
  const NewInventoryItemSheet({super.key});

  @override
  ConsumerState<NewInventoryItemSheet> createState() => _NewInventoryItemSheetState();
}

class _NewInventoryItemSheetState extends ConsumerState<NewInventoryItemSheet> {
  String _category = 'commercial_feed';
  String _unit = 'kg';
  String _supplier = 'Other';
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _usageCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  static const _categories = [
    ('commercial_feed', 'Commercial Feed'),
    ('local_ingredient', 'Local Ingredient'),
    ('health', 'Health Supply'),
    ('equipment', 'Equipment'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _thresholdCtrl.dispose();
    _usageCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final item = InventoryItemModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      category: _category,
      quantity: double.tryParse(_qtyCtrl.text) ?? 0,
      unit: _unit,
      threshold: double.tryParse(_thresholdCtrl.text) ?? 0,
      dailyUsage: double.tryParse(_usageCtrl.text) ?? 0,
      pricePerUnit: double.tryParse(_priceCtrl.text) ?? 0,
      supplier: _supplier,
    );
    await ref.read(inventoryProvider.notifier).add(item);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(lookupsProvider)['inventoryUnits'] ?? ['kg'];
    final suppliers = ref.watch(lookupsProvider)['suppliers'] ?? ['Other'];
    if (!units.contains(_unit)) _unit = units.first;
    if (!suppliers.contains(_supplier)) _supplier = suppliers.first;

    return KkSheet(
      title: 'New Inventory Item',
      saveLabel: 'Add Item',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Category',
            child: DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: _categories
                  .map((c) => DropdownMenuItem(value: c.$1, child: Text(c.$2)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
          ),
          KkField(
            label: 'Item Name',
            child: TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'e.g. Drinker, Spray Pump, Coccidiostat'),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: KkField(
                  label: 'Initial Qty',
                  child: TextFormField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '0'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KkField(
                  label: 'Unit',
                  child: DropdownButtonFormField<String>(
                    value: _unit,
                    decoration: const InputDecoration(),
                    isExpanded: true,
                    items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                    onChanged: (v) => setState(() => _unit = v ?? _unit),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: KkField(
                  label: 'Low Stock Alert',
                  child: TextFormField(
                    controller: _thresholdCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '0'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KkField(
                  label: 'Daily Usage',
                  child: TextFormField(
                    controller: _usageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '0'),
                  ),
                ),
              ),
            ],
          ),
          KkField(
            label: 'Price per Unit (TZS)',
            child: TextFormField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: '0'),
            ),
          ),
          KkField(
            label: 'Supplier',
            child: DropdownButtonFormField<String>(
              value: _supplier,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: suppliers.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _supplier = v ?? _supplier),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
