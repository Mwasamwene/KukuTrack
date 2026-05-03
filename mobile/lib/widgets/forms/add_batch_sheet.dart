import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/flock_model.dart';
import '../../providers/farm_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/task_template_provider.dart';
import '../kk_sheet.dart';

const _birdTypeMap = {
  'Broiler': 'broiler',
  'Layer': 'layer',
  'Kienyeji': 'kienyeji',
  'Improved Kienyeji': 'improved',
};

const _typeLabelMap = {
  'broiler': 'Broiler',
  'layer': 'Layer',
  'kienyeji': 'Kienyeji',
  'improved': 'Improved Kienyeji',
};

const _birdDescs = {
  'Broiler': 'Meat production · 6–8 week grow-out',
  'Layer': 'Egg production · 72-week cycle',
  'Kienyeji': 'Indigenous free-range',
  'Improved Kienyeji': 'Kari/Kukustar improved breed',
};

class AddBatchSheet extends ConsumerStatefulWidget {
  final FlockModel? flock;
  const AddBatchSheet({super.key, this.flock});

  @override
  ConsumerState<AddBatchSheet> createState() => _AddBatchSheetState();
}

class _AddBatchSheetState extends ConsumerState<AddBatchSheet> {
  String? _farmId;
  String _farmName = '';
  String? _birdTypeLabel;
  final _countCtrl = TextEditingController();
  final _houseCtrl = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _defaultsApplied = false;

  bool get _isEditing => widget.flock != null;

  @override
  void initState() {
    super.initState();
    final f = widget.flock;
    if (f != null) {
      _farmId = f.farmId;
      _farmName = f.farmName;
      _birdTypeLabel = _typeLabelMap[f.birdType] ?? f.birdType;
      _countCtrl.text = f.currentCount.toString();
      _houseCtrl.text = f.houseName;
      _startDate = f.startDate;
      _defaultsApplied = true;
    }
  }

  @override
  void dispose() {
    _countCtrl.dispose();
    _houseCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_farmId == null || _birdTypeLabel == null || _houseCtrl.text.trim().isEmpty || _countCtrl.text.isEmpty) return;
    final count = int.tryParse(_countCtrl.text) ?? 0;
    if (count <= 0) return;

    if (_isEditing) {
      final updated = widget.flock!.copyWith(
        farmId: _farmId!,
        farmName: _farmName,
        houseName: _houseCtrl.text.trim(),
        birdType: _birdTypeMap[_birdTypeLabel!] ?? widget.flock!.birdType,
        currentCount: count,
        startDate: _startDate,
      );
      await ref.read(flockProvider.notifier).update(updated);
    } else {
      final flocks = ref.read(flockProvider);
      final batchNum = 'B-${(flocks.length + 1).toString().padLeft(3, '0')}';

      final flock = FlockModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        farmId: _farmId!,
        farmName: _farmName,
        batchNumber: batchNum,
        houseName: _houseCtrl.text.trim(),
        birdType: _birdTypeMap[_birdTypeLabel!] ?? 'broiler',
        initialCount: count,
        currentCount: count,
        startDate: _startDate,
        status: 'active',
      );
      await ref.read(flockProvider.notifier).add(flock);
      await ref.read(healthProvider.notifier).syncWithFlocks([flock]);
      final now = DateTime.now();
      final allTemplates = ref.read(taskTemplateProvider);
      await ref.read(taskProvider.notifier).syncAgeBasedTasks(now, [flock], allTemplates);
    }

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final farms = ref.watch(farmProvider);
    ref.watch(taskTemplateProvider);

    if (!_defaultsApplied && _farmId == null && farms.isNotEmpty) {
      _farmId = farms.first.id;
      _farmName = farms.first.name;
    }

    return KkSheet(
      title: _isEditing ? 'Edit Batch' : 'New Batch Setup',
      saveLabel: _isEditing ? 'Save Changes' : 'Create Batch',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Farm',
            child: DropdownButtonFormField<String>(
              value: _farmId,
              decoration: const InputDecoration(),
              items: farms
                  .map((f) => DropdownMenuItem(value: f.id, child: Text(f.name)))
                  .toList(),
              onChanged: (v) {
                final farm = farms.firstWhere((f) => f.id == v);
                setState(() {
                  _farmId = v;
                  _farmName = farm.name;
                });
              },
            ),
          ),
          KkField(
            label: 'Bird Type',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: _birdTypeLabel,
                  hint: const Text('Select bird type'),
                  decoration: const InputDecoration(),
                  items: _birdTypeMap.keys
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _birdTypeLabel = v),
                ),
                if (_birdTypeLabel != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBg,
                      borderRadius: BorderRadius.circular(8),
                      border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
                    ),
                    child: Text(
                      _birdDescs[_birdTypeLabel] ?? '',
                      style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ],
            ),
          ),
          KkField(
            label: 'Number of Birds',
            child: TextFormField(
              controller: _countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'e.g. 500'),
            ),
          ),
          KkField(
            label: 'House Name',
            child: TextFormField(
              controller: _houseCtrl,
              decoration: const InputDecoration(hintText: 'e.g. House A'),
            ),
          ),
          KkField(
            label: 'Start Date',
            child: GestureDetector(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_startDate.day}/${_startDate.month}/${_startDate.year}',
                        style: const TextStyle(fontSize: 13, color: AppColors.n900),
                      ),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.n400),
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
