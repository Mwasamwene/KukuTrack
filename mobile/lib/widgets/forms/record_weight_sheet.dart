import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/weight_record_model.dart';
import '../../providers/flock_provider.dart';
import '../../providers/weight_provider.dart';
import '../kk_sheet.dart';

class RecordWeightSheet extends ConsumerStatefulWidget {
  const RecordWeightSheet({super.key});

  @override
  ConsumerState<RecordWeightSheet> createState() => _RecordWeightSheetState();
}

class _RecordWeightSheetState extends ConsumerState<RecordWeightSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _flockId;
  String _batchNumber = '';
  int _week = 1;
  final _weightCtrl = TextEditingController();
  final _sampleCtrl = TextEditingController();

  @override
  void dispose() {
    _weightCtrl.dispose();
    _sampleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_flockId == null) return;

    final record = WeightRecordModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      flockId: _flockId!,
      batchNumber: _batchNumber,
      week: _week,
      avgWeightGrams: double.parse(_weightCtrl.text.trim()),
      sampleSize: int.tryParse(_sampleCtrl.text.trim()) ?? 20,
      date: DateTime.now(),
    );
    await ref.read(weightProvider.notifier).add(record);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final broilers = ref.watch(flockProvider)
        .where((f) => f.birdType == 'broiler' && f.status == 'active')
        .toList();
    if (_flockId == null && broilers.isNotEmpty) {
      _flockId = broilers.first.id;
      _batchNumber = broilers.first.batchNumber;
    }

    return KkSheet(
      title: 'Record Weight',
      saveLabel: 'Save Weight',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            KkField(
              label: 'Batch',
              child: DropdownButtonFormField<String>(
                value: _flockId,
                decoration: const InputDecoration(),
                items: broilers
                    .map((f) => DropdownMenuItem(value: f.id, child: Text(f.displayLabel)))
                    .toList(),
                onChanged: (v) {
                  final f = broilers.firstWhere((f) => f.id == v);
                  setState(() {
                    _flockId = v;
                    _batchNumber = f.batchNumber;
                  });
                },
                validator: (v) => v == null ? 'Select a batch' : null,
              ),
            ),
            KkField(
              label: 'Week',
              child: DropdownButtonFormField<int>(
                value: _week,
                decoration: const InputDecoration(),
                items: List.generate(12, (i) => i + 1)
                    .map((w) => DropdownMenuItem(value: w, child: Text('Week $w')))
                    .toList(),
                onChanged: (v) => setState(() => _week = v ?? _week),
              ),
            ),
            KkField(
              label: 'Average Weight (g)',
              child: TextFormField(
                controller: _weightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'e.g. 1950'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if ((double.tryParse(v.trim()) ?? 0) <= 0) return 'Must be > 0';
                  return null;
                },
              ),
            ),
            KkField(
              label: 'Sample Size (birds)',
              child: TextFormField(
                controller: _sampleCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'e.g. 20'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
