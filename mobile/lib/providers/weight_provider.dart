import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/weight_record_model.dart';
import '../core/services/sync_service.dart';

class WeightNotifier extends StateNotifier<List<WeightRecordModel>> {
  WeightNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('weights');
    state = rows.map(WeightRecordModel.fromMap).toList();
  }

  Future<void> reload() => _load();

  Future<void> add(WeightRecordModel record) async {
    await _db.upsert('weights', record.toMap());
    await SyncMeta.markDirty('weight', record.id);
    state = [...state, record];
  }

  List<WeightRecordModel> forFlock(String flockId) =>
      state.where((w) => w.flockId == flockId).toList()
        ..sort((a, b) => a.week.compareTo(b.week));
}

final weightProvider = StateNotifierProvider<WeightNotifier, List<WeightRecordModel>>(
  (_) => WeightNotifier(),
);
