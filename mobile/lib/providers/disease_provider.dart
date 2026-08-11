import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/disease_model.dart';
import '../core/services/sync_service.dart';

class DiseaseNotifier extends StateNotifier<List<DiseaseModel>> {
  DiseaseNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('diseases');
    state = rows.map(DiseaseModel.fromMap).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> reload() => _load();

  Future<void> add(DiseaseModel d) async {
    await _db.upsert('diseases', d.toMap());
    await SyncMeta.markDirty('disease', d.id);
    state = [...state, d]..sort((a, b) => b.date.compareTo(a.date));
  }

  int get todayCount {
    final now = DateTime.now();
    return state
        .where((d) => d.date.year == now.year && d.date.month == now.month && d.date.day == now.day)
        .fold(0, (sum, d) => sum + d.affectedCount);
  }

  int get last7dCount {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return state.where((d) => d.date.isAfter(cutoff)).fold(0, (sum, d) => sum + d.affectedCount);
  }
}

final diseaseProvider = StateNotifierProvider<DiseaseNotifier, List<DiseaseModel>>(
  (_) => DiseaseNotifier(),
);
