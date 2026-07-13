import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/poultry_constants.dart';
import '../../core/models/egg_collection_model.dart';
import '../../core/models/flock_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/egg_provider.dart';
import '../../providers/flock_provider.dart';
import '../kk_sheet.dart';

class RecordEggsSheet extends ConsumerStatefulWidget {
  const RecordEggsSheet({super.key});

  @override
  ConsumerState<RecordEggsSheet> createState() => _RecordEggsSheetState();
}

class _RecordEggsSheetState extends ConsumerState<RecordEggsSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _flockId;
  String _location = '';
  final _goodCtrl = TextEditingController();
  final _brokenCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _goodCtrl.dispose();
    _brokenCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  int get _total => (int.tryParse(_goodCtrl.text) ?? 0) + (int.tryParse(_brokenCtrl.text) ?? 0);

  int _ageDays(FlockModel f) => DateTime.now().difference(f.startDate).inDays;

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_flockId == null) return;

    final record = EggCollectionModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      flockId: _flockId!,
      location: _location,
      goodEggs: int.tryParse(_goodCtrl.text.trim()) ?? 0,
      brokenEggs: int.tryParse(_brokenCtrl.text.trim()) ?? 0,
      date: DateTime.now(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await ref.read(eggProvider.notifier).add(record);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final layerFlocks = ref.watch(flockProvider)
        .where((f) => f.status == 'active' && (f.birdType == 'layer' || f.birdType == 'kienyeji' || f.birdType == 'improved'))
        .toList();
    final layers = layerFlocks.where((f) => _ageDays(f) >= minLayingAgeDays).toList();
    final tooYoung = layerFlocks.where((f) => _ageDays(f) < minLayingAgeDays).toList();

    if ((_flockId == null || layers.where((f) => f.id == _flockId).isEmpty) && layers.isNotEmpty) {
      _flockId = layers.first.id;
      _location = '${layers.first.houseName} (${layers.first.birdTypeLabel})';
    }

    return KkSheet(
      title: 'Record Eggs Collected',
      saveLabel: 'Record Eggs',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            if (layers.isEmpty)
              Container(
                padding: EdgeInsets.all(context.r(14)),
                margin: EdgeInsets.only(bottom: context.r(12)),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  border: Border.all(color: AppColors.amberBorder),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  tooYoung.isNotEmpty
                      ? 'No batches old enough to lay yet. Birds must be ${minLayingAgeDays ~/ 30}+ months old '
                          '(youngest is ${tooYoung.map(_ageDays).reduce((a, b) => a > b ? a : b)} days old).'
                      : 'No active layer, kienyeji, or improved batches yet. Add one in Farms & Batches first.',
                  style: TextStyle(fontSize: context.sp(12), color: AppColors.amber),
                ),
              ),
            KkField(
              label: 'House / Area',
              child: layers.isEmpty
                  ? const InputDecorator(
                      decoration: InputDecoration(),
                      child: Text('No eligible batches', style: TextStyle(color: AppColors.n400)),
                    )
                  : DropdownButtonFormField<String>(
                      value: _flockId,
                      decoration: const InputDecoration(),
                      items: layers
                          .map((f) => DropdownMenuItem(
                                value: f.id,
                                child: Text('${f.houseName} (${f.birdTypeLabel})'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        final f = layers.firstWhere((f) => f.id == v);
                        setState(() {
                          _flockId = v;
                          _location = '${f.houseName} (${f.birdTypeLabel})';
                        });
                      },
                      validator: (v) => v == null ? 'Select a house' : null,
                    ),
            ),
            Row(
              children: [
                Expanded(
                  child: KkField(
                    label: 'Good Eggs',
                    child: TextFormField(
                      controller: _goodCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: 'e.g. 240'),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final good = int.tryParse(v?.trim() ?? '') ?? 0;
                        final broken = int.tryParse(_brokenCtrl.text.trim()) ?? 0;
                        if (good + broken == 0) return 'Enter at least one egg';
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KkField(
                    label: 'Broken',
                    child: TextFormField(
                      controller: _brokenCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: 'e.g. 4'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              ],
            ),
            KkField(
              label: 'Total (auto)',
              child: TextFormField(
                readOnly: true,
                decoration: InputDecoration(hintText: _total > 0 ? _total.toString() : '0'),
              ),
            ),
            KkField(
              label: 'Notes (optional)',
              child: TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(hintText: 'Any observations...'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
