import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/expenditure_model.dart';
import '../../core/models/inventory_item_model.dart';
import '../../providers/expenditure_provider.dart';
import '../../providers/farm_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

const _kCustomName = '__custom__';

class NewInventoryItemSheet extends ConsumerStatefulWidget {
  const NewInventoryItemSheet({super.key});

  @override
  ConsumerState<NewInventoryItemSheet> createState() => _NewInventoryItemSheetState();
}

class _NewInventoryItemSheetState extends ConsumerState<NewInventoryItemSheet> {
  final _formKey = GlobalKey<FormState>();
  String _category = 'feed';
  String _unit = 'kg';
  String _supplier = 'Other';
  String? _farmId;
  String _nameSelection = _kCustomName;
  final _customNameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _usageCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  static const _categories = [
    ('feed', 'Feed'),
    ('equipment', 'Equipment'),
    ('medication', 'Medication'),
  ];

  static const _lookupKeyByCategory = {
    'feed': 'inventoryFeeds',
    'equipment': 'inventoryEquipment',
    'medication': 'inventoryMedications',
  };

  @override
  void dispose() {
    _customNameCtrl.dispose();
    _qtyCtrl.dispose();
    _thresholdCtrl.dispose();
    _usageCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final name = _nameSelection == _kCustomName ? _customNameCtrl.text.trim() : _nameSelection;
    if (name.isEmpty || _farmId == null) return;

    final quantity = double.tryParse(_qtyCtrl.text) ?? 0;
    final pricePerUnit = double.tryParse(_priceCtrl.text) ?? 0;

    final item = InventoryItemModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      farmId: _farmId!,
      name: name,
      category: _category,
      quantity: quantity,
      unit: _unit,
      threshold: double.tryParse(_thresholdCtrl.text) ?? 0,
      dailyUsage: double.tryParse(_usageCtrl.text) ?? 0,
      pricePerUnit: pricePerUnit,
      supplier: _supplier,
    );
    await ref.read(inventoryProvider.notifier).add(item);

    // Remember ad-hoc item names so they're available next time (editable in Settings).
    if (_nameSelection == _kCustomName) {
      await ref.read(lookupsProvider.notifier).addItem(_lookupKeyByCategory[_category]!, name);
    }

    // Record the purchase cost so the backend can compute profit/loss.
    if (quantity > 0 && pricePerUnit > 0) {
      await ref.read(expenditureProvider.notifier).add(ExpenditureModel(
            id: '${item.id}_purchase',
            category: item.expenditureCategoryLabel,
            description: '$name — ${quantity.toStringAsFixed(quantity % 1 == 0 ? 0 : 1)} $_unit (initial stock)',
            amount: pricePerUnit * quantity,
            quantity: quantity,
            date: DateTime.now(),
            itemId: item.id,
            itemName: name,
            appliesToInventory: false,
          ));
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(lookupsProvider)['inventoryUnits'] ?? ['kg'];
    final suppliers = ref.watch(lookupsProvider)['suppliers'] ?? ['Other'];
    final itemNames = ref.watch(lookupsProvider)[_lookupKeyByCategory[_category]] ?? [];
    if (!units.contains(_unit)) _unit = units.first;
    if (!suppliers.contains(_supplier)) _supplier = suppliers.first;
    if (_nameSelection != _kCustomName && !itemNames.contains(_nameSelection)) {
      _nameSelection = itemNames.isNotEmpty ? itemNames.first : _kCustomName;
    }
    final farms = ref.watch(farmProvider);
    if (_farmId == null && farms.isNotEmpty) _farmId = farms.first.id;

    return KkSheet(
      title: 'New Inventory Item',
      saveLabel: 'Add Item',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
        children: [
          KkField(
            label: 'Farm',
            child: DropdownButtonFormField<String>(
              value: _farmId,
              decoration: const InputDecoration(),
              items: farms.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))).toList(),
              onChanged: (v) => setState(() => _farmId = v),
            ),
          ),
          KkField(
            label: 'Category',
            child: DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: _categories
                  .map((c) => DropdownMenuItem(value: c.$1, child: Text(c.$2)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _category = v;
                  final names = ref.read(lookupsProvider)[_lookupKeyByCategory[_category]] ?? [];
                  _nameSelection = names.isNotEmpty ? names.first : _kCustomName;
                });
              },
            ),
          ),
          KkField(
            label: 'Item Name',
            child: DropdownButtonFormField<String>(
              value: _nameSelection,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: [
                ...itemNames.map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis))),
                const DropdownMenuItem(value: _kCustomName, child: Text('+ Add new item...')),
              ],
              onChanged: (v) => setState(() => _nameSelection = v ?? _kCustomName),
            ),
          ),
          if (_nameSelection == _kCustomName)
            KkField(
              label: 'New Item Name',
              child: TextFormField(
                controller: _customNameCtrl,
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
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Required';
                      return null;
                    },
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
              decoration: const InputDecoration(hintText: 'Required'),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Required — needed to track feed/stock cost';
                return null;
              },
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
      ),
    );
  }
}
