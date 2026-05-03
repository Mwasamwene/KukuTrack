import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/mortality_model.dart';
import '../../providers/flock_provider.dart';
import '../../providers/lookups_provider.dart';
import '../../providers/mortality_provider.dart';
import '../kk_sheet.dart';

class RecordMortalitySheet extends ConsumerStatefulWidget {
  const RecordMortalitySheet({super.key});

  @override
  ConsumerState<RecordMortalitySheet> createState() => _RecordMortalitySheetState();
}

class _RecordMortalitySheetState extends ConsumerState<RecordMortalitySheet> {
  final _formKey = GlobalKey<FormState>();
  final _countCtrl = TextEditingController();
  String? _flockId;
  String _flockName = '';
  String _cause = 'Unknown';
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _countCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_flockId == null) return;

    final record = MortalityModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      count: int.parse(_countCtrl.text.trim()),
      flockId: _flockId!,
      flockName: _flockName,
      cause: _cause,
      date: DateTime.now(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await ref.read(mortalityProvider.notifier).add(record);
    final flock = ref.read(flockProvider).firstWhere((f) => f.id == _flockId!);
    final deathCount = int.parse(_countCtrl.text.trim());
    final newCount = (flock.currentCount - deathCount).clamp(0, flock.currentCount);
    await ref.read(flockProvider.notifier).update(flock.copyWith(currentCount: newCount));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final flocks = ref.watch(flockProvider).where((f) => f.status == 'active').toList();
    final causes = ref.watch(lookupsProvider)['mortalityCauses'] ?? const ['Unknown'];
    if (_flockId == null && flocks.isNotEmpty) {
      _flockId = flocks.first.id;
      _flockName = flocks.first.displayLabel;
    }
    if (!causes.contains(_cause)) _cause = causes.last;

    return KkSheet(
      title: 'Record Mortality',
      saveLabel: 'Record Mortality',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            KkField(
              label: 'Number of Birds',
              child: TextFormField(
                controller: _countCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'e.g. 3'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  final n = int.tryParse(v.trim());
                  if (n == null || n <= 0) return 'Enter a number greater than 0';
                  return null;
                },
              ),
            ),
            KkField(
              label: 'Batch / House',
              child: DropdownButtonFormField<String>(
                value: _flockId,
                decoration: const InputDecoration(),
                items: flocks
                    .map((f) => DropdownMenuItem(value: f.id, child: Text(f.displayLabel)))
                    .toList(),
                onChanged: (v) {
                  final f = flocks.firstWhere((f) => f.id == v);
                  setState(() {
                    _flockId = v;
                    _flockName = f.displayLabel;
                  });
                },
                validator: (v) => v == null ? 'Select a batch' : null,
              ),
            ),
            KkField(
              label: 'Probable Cause',
              child: DropdownButtonFormField<String>(
                value: _cause,
                decoration: const InputDecoration(),
                items: causes
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _cause = v ?? _cause),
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
