import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../core/database/app_database.dart';
import '../core/models/flock_model.dart';
import '../core/models/task_model.dart';
import '../core/models/task_template_model.dart';
import '../core/services/sync_service.dart';

class TaskNotifier extends StateNotifier<List<TaskModel>> {
  DateTime _currentDate;

  TaskNotifier() : _currentDate = DateTime.now(), super([]) {
    _loadForDate(DateTime.now());
  }

  final _db = AppDatabase.instance;

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadForDate(DateTime date) async {
    final key = _dateKey(date);
    final rows = await _db.getTasksForDate(key);
    final tasks = rows.map(TaskModel.fromMap).toList();

    state = tasks;
  }

  Future<void> changeDate(DateTime date) async {
    _currentDate = date;
    await _loadForDate(date);
  }

  Future<void> reload() => _loadForDate(_currentDate);

  Future<void> toggle(String id) async {
    final task = state.firstWhere((t) => t.id == id);
    final updated = task.copyWith(isDone: !task.isDone, isOverdue: false);
    await _db.upsert('tasks', updated.toMap());
    await SyncMeta.markDirty('task', updated.id);
    state = state.map((t) => t.id == id ? updated : t).toList();
  }

  Future<void> add(TaskModel task) async {
    await _db.upsert('tasks', task.toMap());
    await SyncMeta.markDirty('task', task.id);
    if (_dateKey(task.date) == _dateKey(_currentDate)) {
      state = [...state, task];
    }
  }

  /// Generates tasks for [date] for each active flock whose age meets the
  /// template's minAgeDays threshold. Uses deterministic IDs so duplicate
  /// calls are safe (ConflictAlgorithm.ignore). Also updates _currentDate.
  Future<void> syncAgeBasedTasks(
    DateTime date,
    List<FlockModel> flocks,
    List<TaskTemplateModel> templates,
  ) async {
    _currentDate = date;
    final dateKey = _dateKey(date);
    final activeFlocks = flocks.where((f) => f.status == 'active').toList();
    final database = await _db.db;

    for (final flock in activeFlocks) {
      final ageDays = date.difference(flock.startDate).inDays;
      final relevant = templates.where(
        (t) => t.birdType == flock.birdType && ageDays >= t.minAgeDays,
      );
      for (final tmpl in relevant) {
        final taskId = '${dateKey}_${flock.id}_${tmpl.id}';
        final task = TaskModel(
          id: taskId,
          farmId: flock.farmId,
          name: '${tmpl.name} · ${flock.houseName}',
          birdType: flock.birdType,
          badgeLabel: flock.birdTypeLabel,
          period: tmpl.period,
          time: tmpl.time,
          isDone: false,
          isOverdue: false,
          date: date,
        );
        await database.insert(
          'tasks',
          AppDatabase.normBools(task.toMap()),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
    await _loadForDate(date);
  }

  List<TaskModel> get morning => state.where((t) => t.period == 'morning').toList();
  List<TaskModel> get midday => state.where((t) => t.period == 'midday').toList();
  List<TaskModel> get evening => state.where((t) => t.period == 'evening').toList();
  int get completedCount => state.where((t) => t.isDone).length;
  int get totalCount => state.length;
}

final taskProvider = StateNotifierProvider<TaskNotifier, List<TaskModel>>(
  (_) => TaskNotifier(),
);
