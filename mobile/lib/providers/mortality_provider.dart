import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/mortality_model.dart';
import '../core/services/sync_service.dart';

class MortalityNotifier extends StateNotifier<List<MortalityModel>> {
  MortalityNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('mortality');
    state = rows.map(MortalityModel.fromMap).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> reload() => _load();

  Future<void> add(MortalityModel record) async {
    await _db.upsert('mortality', record.toMap());
    await SyncMeta.markDirty('mortality', record.id);
    state = [record, ...state];
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  int get todayCount => state.where((m) => _isToday(m.date)).fold(0, (sum, m) => sum + m.count);

  int get last7dCount {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return state.where((m) => m.date.isAfter(cutoff)).fold(0, (sum, m) => sum + m.count);
  }
}

final mortalityProvider = StateNotifierProvider<MortalityNotifier, List<MortalityModel>>(
  (_) => MortalityNotifier(),
);
