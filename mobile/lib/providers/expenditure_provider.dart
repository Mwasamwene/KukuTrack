import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/expenditure_model.dart';
import '../core/services/sync_service.dart';

class ExpenditureNotifier extends StateNotifier<List<ExpenditureModel>> {
  ExpenditureNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('expenditures');
    state = rows.map(ExpenditureModel.fromMap).toList();
  }

  Future<void> add(ExpenditureModel expenditure) async {
    await _db.upsert('expenditures', expenditure.toMap());
    await SyncMeta.markDirty('expenditure', expenditure.id);
    state = [...state, expenditure];
  }
}

final expenditureProvider = StateNotifierProvider<ExpenditureNotifier, List<ExpenditureModel>>(
  (_) => ExpenditureNotifier(),
);
