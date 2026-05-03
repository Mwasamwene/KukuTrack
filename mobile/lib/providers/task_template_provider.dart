import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/models/task_template_model.dart';

class TaskTemplateNotifier extends StateNotifier<List<TaskTemplateModel>> {
  TaskTemplateNotifier() : super([]) {
    _load();
  }

  final _db = AppDatabase.instance;

  Future<void> _load() async {
    if (await _db.count('task_templates') == 0) {
      await _seedDefaults();
    } else {
      final rows = await _db.getAll('task_templates');
      state = rows.map(TaskTemplateModel.fromMap).toList();
    }
  }

  Future<void> _seedDefaults() async {
    final defaults = [
      // Broiler
      const TaskTemplateModel(id: 'tt_br_1', birdType: 'broiler', name: 'Feed broilers', period: 'morning', time: '6:00 AM'),
      const TaskTemplateModel(id: 'tt_br_2', birdType: 'broiler', name: 'Check brooder temperature', period: 'morning', time: '6:30 AM'),
      const TaskTemplateModel(id: 'tt_br_3', birdType: 'broiler', name: 'Clean waterers', period: 'morning', time: '7:30 AM'),
      const TaskTemplateModel(id: 'tt_br_4', birdType: 'broiler', name: 'Record feed usage', period: 'midday', time: '12:00 PM'),
      const TaskTemplateModel(id: 'tt_br_5', birdType: 'broiler', name: 'Lock up broiler house', period: 'evening', time: '6:00 PM'),
      // Layer
      const TaskTemplateModel(id: 'tt_la_1', birdType: 'layer', name: 'Feed layers', period: 'morning', time: '6:30 AM'),
      const TaskTemplateModel(id: 'tt_la_2', birdType: 'layer', name: 'Collect eggs', period: 'morning', time: '7:00 AM', minAgeDays: 126),
      const TaskTemplateModel(id: 'tt_la_3', birdType: 'layer', name: 'Clean drinkers', period: 'morning', time: '8:00 AM'),
      const TaskTemplateModel(id: 'tt_la_4', birdType: 'layer', name: 'Collect eggs', period: 'midday', time: '2:00 PM', minAgeDays: 126),
      const TaskTemplateModel(id: 'tt_la_5', birdType: 'layer', name: 'Lock up layer house', period: 'evening', time: '6:00 PM'),
      // Kienyeji
      const TaskTemplateModel(id: 'tt_ki_1', birdType: 'kienyeji', name: 'Release birds', period: 'morning', time: '6:00 AM'),
      const TaskTemplateModel(id: 'tt_ki_2', birdType: 'kienyeji', name: 'Feed kienyeji birds', period: 'morning', time: '7:00 AM'),
      const TaskTemplateModel(id: 'tt_ki_3', birdType: 'kienyeji', name: 'Lock up kienyeji house', period: 'evening', time: '6:00 PM'),
      // Improved Kienyeji
      const TaskTemplateModel(id: 'tt_im_1', birdType: 'improved', name: 'Release birds', period: 'morning', time: '6:00 AM'),
      const TaskTemplateModel(id: 'tt_im_2', birdType: 'improved', name: 'Feed birds', period: 'morning', time: '7:00 AM'),
      const TaskTemplateModel(id: 'tt_im_3', birdType: 'improved', name: 'Lock up house', period: 'evening', time: '6:00 PM'),
    ];
    for (final t in defaults) {
      await _db.upsert('task_templates', t.toMap());
    }
    state = defaults;
  }

  Future<void> add(TaskTemplateModel template) async {
    await _db.upsert('task_templates', template.toMap());
    state = [...state, template];
  }

  Future<void> delete(String id) async {
    await _db.deleteById('task_templates', id);
    state = state.where((t) => t.id != id).toList();
  }

  List<TaskTemplateModel> forBirdType(String birdType) {
    const order = {'morning': 0, 'midday': 1, 'evening': 2};
    return state.where((t) => t.birdType == birdType).toList()
      ..sort((a, b) => (order[a.period] ?? 0).compareTo(order[b.period] ?? 0));
  }
}

final taskTemplateProvider =
    StateNotifierProvider<TaskTemplateNotifier, List<TaskTemplateModel>>(
  (_) => TaskTemplateNotifier(),
);
