import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/feed_log_model.dart';
import '../core/services/sync_service.dart';

class FeedLogNotifier extends StateNotifier<List<FeedLogModel>> {
  FeedLogNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('feed_logs');
    state = rows.map(FeedLogModel.fromMap).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> reload() => _load();

  Future<void> add(FeedLogModel log) async {
    await _db.upsert('feed_logs', log.toMap());
    await SyncMeta.markDirty('feedLog', log.id);
    state = [log, ...state];
  }

  List<FeedLogModel> forFlock(String flockId) =>
      state.where((l) => l.flockId == flockId).toList();

  double get last7dKg {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return state
        .where((l) => l.date.isAfter(cutoff))
        .fold(0.0, (sum, l) => sum + l.amountKg);
  }
}

final feedLogProvider =
    StateNotifierProvider<FeedLogNotifier, List<FeedLogModel>>(
  (_) => FeedLogNotifier(),
);
