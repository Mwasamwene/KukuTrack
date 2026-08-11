import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/expenditure_model.dart';
import '../../core/models/inventory_item_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/expenditure_provider.dart';
import '../../providers/farm_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

const _kCustomName = '__custom__';

class AddStockSheet extends ConsumerStatefulWidget {
  final String? initialItemId;
  const AddStockSheet({super.key, this.initialItemId});

  @override
  ConsumerState<AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends ConsumerState<AddStockSheet> {
  final _formKey = GlobalKey<FormState>();
  String _category = 'feed';
  String _nameSelection = _kCustomName;
  String _unit = 'kg';
  String? _farmId;
  final _customNameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  bool _initialized = false;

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
    _costCtrl.dispose();
    super.dispose();
  }

  /// Pre-selects category/item from an existing item when opened via an
  /// item card's "+ Add Stock" button.
  void _initFromExisting(List<InventoryItemModel> items) {
    if (_initialized) return;
    _initialized = true;
    if (widget.initialItemId == null) return;
    final match = items.where((i) => i.id == widget.initialItemId);
    if (match.isEmpty) return;
    _category = match.first.category;
    _nameSelection = match.first.name;
    _unit = match.first.unit;
    _farmId = match.first.farmId;
  }

  InventoryItemModel? _existingItem(List<InventoryItemModel> items) {
    if (_nameSelection == _kCustomName) return null;
    final match = items.where((i) => i.farmId == _farmId && i.category == _category && i.name == _nameSelection);
    return match.isEmpty ? null : match.first;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final name = _nameSelection == _kCustomName ? _customNameCtrl.text.trim() : _nameSelection;
    if (name.isEmpty || _farmId == null) return;
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (qty <= 0) return;
    final cost = double.tryParse(_costCtrl.text) ?? 0;

    final items = ref.read(inventoryProvider);
    final existing = items.where((i) => i.farmId == _farmId && i.category == _category && i.name == name);

    InventoryItemModel item;
    if (existing.isNotEmpty) {
      item = existing.first;
      await ref.read(inventoryProvider.notifier).addStock(
            item.id,
            qty,
            unitCost: cost > 0 ? cost / qty : null,
          );
    } else {
      item = InventoryItemModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        farmId: _farmId!,
        name: name,
        category: _category,
        quantity: qty,
        unit: _unit,
        threshold: 0,
        dailyUsage: 0,
        pricePerUnit: cost > 0 ? cost / qty : 0,
        supplier: '',
      );
      await ref.read(inventoryProvider.notifier).add(item);
      if (_nameSelection == _kCustomName) {
        await ref.read(lookupsProvider.notifier).addItem(_lookupKeyByCategory[_category]!, name);
      }
    }

    // Record the purchase cost so the backend can compute profit/loss.
    if (cost > 0) {
      await ref.read(expenditureProvider.notifier).add(ExpenditureModel(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            category: item.expenditureCategoryLabel,
            description:
                '$name — ${qty.toStringAsFixed(qty % 1 == 0 ? 0 : 1)} ${item.unit} (${existing.isNotEmpty ? 'restock' : 'initial stock'})',
            amount: cost,
            quantity: qty,
            date: DateTime.now(),
            itemId: item.id,
            itemName: name,
            // Restock: quantity isn't reflected anywhere else yet, apply the
            // delta. New item: quantity is already set by its own creation
            // payload above — applying it again would double it.
            appliesToInventory: existing.isNotEmpty,
          ));
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(inventoryProvider);
    _initFromExisting(items);

    final farms = ref.watch(farmProvider);
    if (_farmId == null && farms.isNotEmpty) _farmId = farms.first.id;

    final lookups = ref.watch(lookupsProvider);
    final units = lookups['inventoryUnits'] ?? ['kg'];
    final configuredNames = lookups[_lookupKeyByCategory[_category]] ?? [];
    if (!units.contains(_unit)) _unit = units.first;

    final existing = _existingItem(items);
    // Only fall back to a default when the current selection isn't a configured
    // name AND doesn't match a real item — otherwise a pre-selected existing
    // item whose name was later removed from Settings would get silently reset.
    if (_nameSelection != _kCustomName && !configuredNames.contains(_nameSelection) && existing == null) {
      _nameSelection = configuredNames.isNotEmpty ? configuredNames.first : _kCustomName;
    }
    // Dropdown `value` must always match one of its `items` — include the
    // current selection even if it's since fallen out of the configured list.
    final itemNames = {
      ...configuredNames,
      if (_nameSelection != _kCustomName) _nameSelection,
    }.toList();

    return KkSheet(
      title: 'Add Stock',
      saveLabel: 'Add to Inventory',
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
              items: _categories.map((c) => DropdownMenuItem(value: c.$1, child: Text(c.$2))).toList(),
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
            label: 'Item',
            child: DropdownButtonFormField<String>(
              value: _nameSelection,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: [
                ...itemNames.map((n) {
                  final match = items.where((i) => i.farmId == _farmId && i.category == _category && i.name == n);
                  return DropdownMenuItem(
                    value: n,
                    child: Row(
                      children: [
                        Expanded(child: Text(n, overflow: TextOverflow.ellipsis)),
                        Text(
                          match.isNotEmpty
                              ? '${match.first.quantity.toStringAsFixed(0)} ${match.first.unit}'
                              : 'new',
                          style: TextStyle(
                            fontSize: context.sp(10),
                            color: match.isNotEmpty ? AppColors.n400 : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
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
          if (existing == null)
            KkField(
              label: 'Unit',
              child: DropdownButtonFormField<String>(
                value: _unit,
                decoration: const InputDecoration(),
                isExpanded: true,
                items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                onChanged: (v) => setState(() => _unit = v ?? _unit),
              ),
            ),
          KkField(
            label: 'Quantity Added',
            child: TextFormField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 100',
                suffixText: existing?.unit ?? _unit,
              ),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Required';
                return null;
              },
            ),
          ),
          KkField(
            label: 'Total Cost (TZS)',
            child: TextFormField(
              controller: _costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Required'),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Required — needed to track stock cost';
                return null;
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        ),
      ),
    );
  }
}
