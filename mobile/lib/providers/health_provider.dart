import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/constants/vaccine_schedules.dart';
import '../core/models/flock_model.dart';
import '../core/models/health_event_model.dart';
import '../core/services/sync_service.dart';

class HealthNotifier extends StateNotifier<List<HealthEventModel>> {
  HealthNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    final rows = await _db.getAll('health_events');
    state = rows.map(HealthEventModel.fromMap).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<void> reload() => _load();

  Future<void> syncWithFlocks(List<FlockModel> flocks) async {
    final existingRows = await _db.getAll('health_events');
    final existingIds = existingRows.map((r) => r['id'] as String).toSet();
    bool changed = false;

    for (final flock in flocks.where((f) => f.status == 'active')) {
      for (final entry in VaccineSchedules.forBirdType(flock.birdType)) {
        final eventId = 'sched_${flock.id}_${entry.key}';
        if (!existingIds.contains(eventId)) {
          final event = HealthEventModel(
            id: eventId,
            flockId: flock.id,
            flockName: '${flock.batchNumber} · ${flock.houseName}',
            eventType: 'vaccination',
            name: entry.name,
            dose: entry.dose,
            scheduledDay: entry.day,
            dueDate: flock.startDate.add(Duration(days: entry.day)),
            isCompleted: false,
          );
          await _db.upsert('health_events', event.toMap());
          await SyncMeta.markDirty('healthEvent', event.id);
          changed = true;
        }
      }
    }

    if (changed) {
      final rows = await _db.getAll('health_events');
      state = rows.map(HealthEventModel.fromMap).toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    }
  }

  Future<void> markComplete(String id, {DateTime? administeredDate, String? notes}) async {
    final event = state.firstWhere((e) => e.id == id);
    final updated = event.copyWith(
      isCompleted: true,
      completedDate: administeredDate ?? DateTime.now(),
      notes: notes,
    );
    await _db.upsert('health_events', updated.toMap());
    await SyncMeta.markDirty('healthEvent', updated.id);
    state = state.map((e) => e.id == id ? updated : e).toList();
  }

  Future<void> add(HealthEventModel event) async {
    await _db.upsert('health_events', event.toMap());
    await SyncMeta.markDirty('healthEvent', event.id);
    state = [...state, event]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  List<HealthEventModel> eventsForFlock(String flockId) =>
      state.where((e) => e.flockId == flockId).toList()
        ..sort((a, b) => (a.scheduledDay ?? 0).compareTo(b.scheduledDay ?? 0));

  List<HealthEventModel> get overdue =>
      state.where((e) => e.isOverdue).toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  List<HealthEventModel> get upcoming =>
      state.where((e) => !e.isCompleted && !e.isOverdue).toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
}

final healthProvider = StateNotifierProvider<HealthNotifier, List<HealthEventModel>>(
  (_) => HealthNotifier(),
);
