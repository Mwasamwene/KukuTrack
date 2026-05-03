import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/task_template_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/task_template_provider.dart';
import '../kk_sheet.dart';

const _birdTypes = [
  ('broiler', 'Broiler'),
  ('layer', 'Layer'),
  ('kienyeji', 'Kienyeji'),
  ('improved', 'Improved'),
];

class TaskTemplatesSheet extends ConsumerStatefulWidget {
  const TaskTemplatesSheet({super.key});

  @override
  ConsumerState<TaskTemplatesSheet> createState() => _TaskTemplatesSheetState();
}

class _TaskTemplatesSheetState extends ConsumerState<TaskTemplatesSheet> {
  String _selectedType = 'broiler';
  bool _showAddForm = false;

  final _nameCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '6:00 AM');
  final _minAgeCtrl = TextEditingController(text: '0');
  String _period = 'morning';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _timeCtrl.dispose();
    _minAgeCtrl.dispose();
    super.dispose();
  }

  Future<void> _addTemplate() async {
    final name = _nameCtrl.text.trim();
    final time = _timeCtrl.text.trim();
    if (name.isEmpty || time.isEmpty) return;
    final minAge = int.tryParse(_minAgeCtrl.text.trim()) ?? 0;
    final template = TaskTemplateModel(
      id: 'tt_${DateTime.now().millisecondsSinceEpoch}',
      birdType: _selectedType,
      name: name,
      period: _period,
      time: time,
      minAgeDays: minAge,
    );
    await ref.read(taskTemplateProvider.notifier).add(template);
    _nameCtrl.clear();
    _timeCtrl.text = '6:00 AM';
    _minAgeCtrl.text = '0';
    setState(() => _showAddForm = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(taskTemplateProvider);
    final templates = ref.read(taskTemplateProvider.notifier).forBirdType(_selectedType);

    return KkSheet(
      title: 'Task Templates',
      saveLabel: 'Done',
      onSave: () => Navigator.pop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Configure default daily tasks per bird type. These automatically generate when a new batch is created.',
            style: TextStyle(fontSize: context.sp(11), color: AppColors.n500, height: 1.5),
          ),
          SizedBox(height: context.r(14)),

          // Bird type tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _birdTypes.map((t) {
                final selected = _selectedType == t.$1;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedType = t.$1;
                    _showAddForm = false;
                  }),
                  child: Container(
                    margin: EdgeInsets.only(right: context.r(8)),
                    padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(7)),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.n100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      t.$2,
                      style: TextStyle(
                        fontSize: context.sp(12),
                        fontWeight: FontWeight.w600,
                        color: selected ? AppColors.white : AppColors.n500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: context.r(14)),

          // Templates list
          if (templates.isEmpty && !_showAddForm)
            Container(
              padding: EdgeInsets.all(context.r(14)),
              decoration: BoxDecoration(
                color: AppColors.n100,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(
                child: Text(
                  'No task templates configured',
                  style: TextStyle(color: AppColors.n400, fontSize: context.sp(12)),
                ),
              ),
            )
          else
            ...templates.map((t) => _TemplateRow(
                  template: t,
                  onDelete: () => ref.read(taskTemplateProvider.notifier).delete(t.id),
                )),

          SizedBox(height: context.r(4)),

          if (_showAddForm)
            _AddForm(
              nameCtrl: _nameCtrl,
              timeCtrl: _timeCtrl,
              minAgeCtrl: _minAgeCtrl,
              period: _period,
              onPeriodChanged: (v) => setState(() => _period = v),
              onCancel: () => setState(() => _showAddForm = false),
              onAdd: _addTemplate,
            )
          else
            TextButton.icon(
              onPressed: () => setState(() => _showAddForm = true),
              icon: Icon(Icons.add_rounded, size: context.r(16), color: AppColors.primary),
              label: Text(
                'Add Task Template',
                style: TextStyle(fontSize: context.sp(12), color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
            ),

          SizedBox(height: context.r(8)),
        ],
      ),
    );
  }
}

class _TemplateRow extends StatelessWidget {
  final TaskTemplateModel template;
  final VoidCallback onDelete;

  const _TemplateRow({required this.template, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final periodIcon = switch (template.period) {
      'morning' => '🌅',
      'midday' => '☀️',
      _ => '🌙',
    };

    return Container(
      margin: EdgeInsets.only(bottom: context.r(6)),
      padding: EdgeInsets.symmetric(horizontal: context.r(12), vertical: context.r(10)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.n200),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Text(periodIcon, style: TextStyle(fontSize: context.sp(14))),
          SizedBox(width: context.r(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.name,
                  style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w500, color: AppColors.n900),
                ),
                Text(
                  '${template.period[0].toUpperCase()}${template.period.substring(1)} · ${template.time}'
                  '${template.minAgeDays > 0 ? ' · From day ${template.minAgeDays}' : ''}',
                  style: TextStyle(fontSize: context.sp(10), color: AppColors.n400),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDelete,
            child: Padding(
              padding: EdgeInsets.all(context.r(4)),
              child: Icon(Icons.delete_outline_rounded, size: context.r(18), color: AppColors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddForm extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController timeCtrl;
  final TextEditingController minAgeCtrl;
  final String period;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onCancel;
  final VoidCallback onAdd;

  const _AddForm({
    required this.nameCtrl,
    required this.timeCtrl,
    required this.minAgeCtrl,
    required this.period,
    required this.onPeriodChanged,
    required this.onCancel,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.r(12)),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NEW TASK',
            style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 0.6),
          ),
          SizedBox(height: context.r(10)),
          TextFormField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Task name', hintText: 'e.g. Feed birds'),
          ),
          SizedBox(height: context.r(10)),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: period,
                  decoration: const InputDecoration(labelText: 'Period'),
                  items: const [
                    DropdownMenuItem(value: 'morning', child: Text('Morning')),
                    DropdownMenuItem(value: 'midday', child: Text('Midday')),
                    DropdownMenuItem(value: 'evening', child: Text('Evening')),
                  ],
                  onChanged: (v) => onPeriodChanged(v ?? period),
                ),
              ),
              SizedBox(width: context.r(10)),
              Expanded(
                child: TextFormField(
                  controller: timeCtrl,
                  decoration: const InputDecoration(labelText: 'Time', hintText: '6:00 AM'),
                ),
              ),
            ],
          ),
          SizedBox(height: context.r(10)),
          TextFormField(
            controller: minAgeCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Min bird age (days)',
              hintText: '0 = from day one',
            ),
          ),
          SizedBox(height: context.r(12)),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
              ),
              SizedBox(width: context.r(10)),
              Expanded(
                child: ElevatedButton(
                  onPressed: onAdd,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  child: const Text('Add', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
