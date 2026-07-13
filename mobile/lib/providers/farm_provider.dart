import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/farm_model.dart';
import '../core/services/sync_service.dart';

class FarmNotifier extends StateNotifier<List<FarmModel>> {
  FarmNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('farms');
    state = rows.map(FarmModel.fromMap).toList();
  }

  Future<void> add(FarmModel farm) async {
    await _db.upsert('farms', farm.toMap());
    await SyncMeta.markDirty('farm', farm.id);
    state = [...state, farm];
  }

  Future<void> update(FarmModel farm) async {
    await _db.upsert('farms', farm.toMap());
    await SyncMeta.markDirty('farm', farm.id);
    state = state.map((f) => f.id == farm.id ? farm : f).toList();
  }

  Future<void> delete(String id) async {
    await _db.deleteById('farms', id);
    state = state.where((f) => f.id != id).toList();
  }
}

final farmProvider = StateNotifierProvider<FarmNotifier, List<FarmModel>>(
  (_) => FarmNotifier(),
);
