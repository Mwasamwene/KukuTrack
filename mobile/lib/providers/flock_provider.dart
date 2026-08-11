import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/flock_model.dart';
import '../core/services/sync_service.dart';

class FlockNotifier extends StateNotifier<List<FlockModel>> {
  FlockNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('flocks');
    state = rows.map(FlockModel.fromMap).toList();
  }

  Future<void> reload() => _load();

  Future<void> add(FlockModel flock) async {
    await _db.upsert('flocks', flock.toMap());
    await SyncMeta.markDirty('flock', flock.id);
    state = [...state, flock];
  }

  Future<void> update(FlockModel flock) async {
    await _db.upsert('flocks', flock.toMap());
    await SyncMeta.markDirty('flock', flock.id);
    state = state.map((f) => f.id == flock.id ? flock : f).toList();
  }

  Future<void> delete(String id) async {
    await _db.deleteById('flocks', id);
    state = state.where((f) => f.id != id).toList();
  }

  List<FlockModel> byFarm(String farmId) => state.where((f) => f.farmId == farmId).toList();
  List<FlockModel> get active => state.where((f) => f.status == 'active').toList();
}

final flockProvider = StateNotifierProvider<FlockNotifier, List<FlockModel>>(
  (_) => FlockNotifier(),
);
