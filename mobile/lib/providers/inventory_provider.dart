import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/inventory_item_model.dart';
import '../core/services/sync_service.dart';

class InventoryNotifier extends StateNotifier<List<InventoryItemModel>> {
  InventoryNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('inventory');
    state = rows.map(InventoryItemModel.fromMap).toList();
  }

  Future<void> reload() => _load();

  Future<void> add(InventoryItemModel item) async {
    await _db.upsert('inventory', item.toMap());
    await SyncMeta.markDirty('inventory', item.id);
    state = [...state, item];
  }

  Future<void> update(InventoryItemModel item) async {
    await _db.upsert('inventory', item.toMap());
    await SyncMeta.markDirty('inventory', item.id);
    state = state.map((i) => i.id == item.id ? item : i).toList();
  }

  Future<void> addStock(String id, double amount, {double? unitCost}) async {
    final item = state.firstWhere((i) => i.id == id);
    await update(item.copyWith(
      quantity: item.quantity + amount,
      pricePerUnit: unitCost ?? item.pricePerUnit,
    ));
  }

  Future<void> deductStock(String id, double amount) async {
    final item = state.firstWhere((i) => i.id == id);
    final newQty = (item.quantity - amount).clamp(0.0, double.infinity);
    await update(item.copyWith(quantity: newQty));
  }

  InventoryItemModel? findByName(String name) {
    final lower = name.toLowerCase();
    final matches = state.where((i) => i.name.toLowerCase().contains(lower)).toList();
    return matches.isEmpty ? null : matches.first;
  }

  Future<void> delete(String id) async {
    await _db.deleteById('inventory', id);
    state = state.where((i) => i.id != id).toList();
  }

  List<InventoryItemModel> get feedItems =>
      state.where((i) => i.category == 'feed').toList();
  List<InventoryItemModel> get equipmentItems =>
      state.where((i) => i.category == 'equipment').toList();
  List<InventoryItemModel> get medicationItems =>
      state.where((i) => i.category == 'medication').toList();
  List<InventoryItemModel> get lowStock =>
      state.where((i) => i.isLow || i.isOut).toList();
  double get totalFeedKg =>
      state.where((i) => i.category == 'feed').fold(0, (sum, i) => sum + i.quantity);
}

final inventoryProvider = StateNotifierProvider<InventoryNotifier, List<InventoryItemModel>>(
  (_) => InventoryNotifier(),
);
