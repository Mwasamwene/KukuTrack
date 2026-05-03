import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/egg_collection_model.dart';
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
    final layers = ref.watch(flockProvider)
        .where((f) => f.birdType == 'layer' || f.birdType == 'kienyeji' || f.birdType == 'improved')
        .toList();

    if (_flockId == null && layers.isNotEmpty) {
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
            KkField(
              label: 'House / Area',
              child: DropdownButtonFormField<String>(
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
