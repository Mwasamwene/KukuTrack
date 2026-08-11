import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/sale_model.dart';
import '../core/services/sync_service.dart';

class SaleNotifier extends StateNotifier<List<SaleModel>> {
  SaleNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('sales');
    state = rows.map(SaleModel.fromMap).toList()
      ..sort((a, b) => b.saleDate.compareTo(a.saleDate));
  }

  Future<void> reload() => _load();

  Future<void> add(SaleModel sale) async {
    await _db.upsert('sales', sale.toMap());
    await SyncMeta.markDirty('sale', sale.id);
    state = [sale, ...state];
  }

  Future<void> receivePayment(String id, double amount) async {
    final sale = state.firstWhere((s) => s.id == id);
    final newPaid = (sale.amountPaid + amount).clamp(0.0, sale.totalAmount);
    final updated = sale.copyWith(amountPaid: newPaid);
    await _db.upsert('sales', updated.toMap());
    await SyncMeta.markDirty('sale', updated.id);
    state = state.map((s) => s.id == id ? updated : s).toList();
  }

  Future<void> delete(String id) async {
    await _db.deleteById('sales', id);
    state = state.where((s) => s.id != id).toList();
  }

  List<SaleModel> get creditSales => state.where((s) => s.isCredit && !s.isPaid).toList();
  double get totalRevenue => state.fold(0, (sum, s) => sum + s.amountPaid);
  double get creditBalance => state.fold(0, (sum, s) => sum + s.balance);
}

final saleProvider = StateNotifierProvider<SaleNotifier, List<SaleModel>>(
  (_) => SaleNotifier(),
);
