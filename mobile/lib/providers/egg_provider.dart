import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/egg_collection_model.dart';
import '../core/services/sync_service.dart';

class EggNotifier extends StateNotifier<List<EggCollectionModel>> {
  EggNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('eggs');
    state = rows.map(EggCollectionModel.fromMap).toList();
  }

  Future<void> reload() => _load();

  Future<void> add(EggCollectionModel collection) async {
    await _db.upsert('eggs', collection.toMap());
    await SyncMeta.markDirty('egg', collection.id);
    state = [...state, collection];
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  List<EggCollectionModel> get today => state.where((e) => _isToday(e.date)).toList();
  int get todayTotal => today.fold(0, (sum, e) => sum + e.totalEggs);
}

final eggProvider = StateNotifierProvider<EggNotifier, List<EggCollectionModel>>(
  (_) => EggNotifier(),
);
