import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/task_model.dart';
import '../../providers/farm_provider.dart';
import '../../providers/task_provider.dart';
import '../kk_sheet.dart';

const _birdTypeOptions = [
  ('broiler', 'Broiler'),
  ('layer', 'Layer'),
  ('kienyeji', 'Kienyeji'),
  ('improved', 'Improved Kienyeji'),
];

class AddTaskSheet extends ConsumerStatefulWidget {
  const AddTaskSheet({super.key});

  @override
  ConsumerState<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends ConsumerState<AddTaskSheet> {
  final _nameCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '6:00 AM');
  String _birdType = 'broiler';
  String _period = 'morning';
  DateTime _date = DateTime.now();
  String? _farmId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final time = _timeCtrl.text.trim();
    if (name.isEmpty || time.isEmpty || _farmId == null) return;

    final label = _birdTypeOptions.firstWhere((t) => t.$1 == _birdType).$2;

    final task = TaskModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      farmId: _farmId!,
      name: name,
      birdType: _birdType,
      badgeLabel: label,
      period: _period,
      time: time,
      isDone: false,
      isOverdue: false,
      date: _date,
    );
    await ref.read(taskProvider.notifier).add(task);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final farms = ref.watch(farmProvider);
    if (_farmId == null && farms.isNotEmpty) _farmId = farms.first.id;

    return KkSheet(
      title: 'Add Task',
      saveLabel: 'Add Task',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Farm',
            child: DropdownButtonFormField<String>(
              value: _farmId,
              decoration: const InputDecoration(),
              items: farms.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))).toList(),
              onChanged: (v) => setState(() => _farmId = v),
            ),
          ),
          KkField(
            label: 'Task Name',
            child: TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'e.g. Feed broilers · House A'),
            ),
          ),
          KkField(
            label: 'Bird Type',
            child: DropdownButtonFormField<String>(
              value: _birdType,
              decoration: const InputDecoration(),
              items: _birdTypeOptions
                  .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                  .toList(),
              onChanged: (v) => setState(() => _birdType = v ?? _birdType),
            ),
          ),
          KkField(
            label: 'Period',
            child: DropdownButtonFormField<String>(
              value: _period,
              decoration: const InputDecoration(),
              items: const [
                DropdownMenuItem(value: 'morning', child: Text('Morning')),
                DropdownMenuItem(value: 'midday', child: Text('Midday')),
                DropdownMenuItem(value: 'evening', child: Text('Evening')),
              ],
              onChanged: (v) => setState(() => _period = v ?? _period),
            ),
          ),
          KkField(
            label: 'Time',
            child: TextFormField(
              controller: _timeCtrl,
              decoration: const InputDecoration(hintText: 'e.g. 6:00 AM'),
            ),
          ),
          KkField(
            label: 'Date',
            child: GestureDetector(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_date.day}/${_date.month}/${_date.year}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
