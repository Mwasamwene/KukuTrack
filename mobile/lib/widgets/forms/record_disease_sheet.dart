import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/disease_model.dart';
import '../../providers/disease_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

class RecordDiseaseSheet extends ConsumerStatefulWidget {
  const RecordDiseaseSheet({super.key});

  @override
  ConsumerState<RecordDiseaseSheet> createState() => _RecordDiseaseSheetState();
}

class _RecordDiseaseSheetState extends ConsumerState<RecordDiseaseSheet> {
  String? _flockId;
  String _flockName = '';
  String _diseaseName = 'Coccidiosis';
  final _countCtrl = TextEditingController();
  final _treatmentCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _countCtrl.dispose();
    _treatmentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final count = int.tryParse(_countCtrl.text) ?? 0;
    if (_flockId == null || count <= 0) return;

    final record = DiseaseModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      flockId: _flockId!,
      flockName: _flockName,
      diseaseName: _diseaseName,
      date: DateTime.now(),
      affectedCount: count,
      treatment: _treatmentCtrl.text.trim().isEmpty ? null : _treatmentCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await ref.read(diseaseProvider.notifier).add(record);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final flocks = ref.watch(flockProvider).where((f) => f.status == 'active').toList();
    final diseases = ref.watch(lookupsProvider)['diseases'] ?? ['Unknown'];

    if (_flockId == null && flocks.isNotEmpty) {
      _flockId = flocks.first.id;
      _flockName = flocks.first.displayLabel;
    }
    if (!diseases.contains(_diseaseName)) _diseaseName = diseases.first;

    return KkSheet(
      title: 'Log Disease',
      saveLabel: 'Save Record',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Batch / House',
            child: DropdownButtonFormField<String>(
              value: _flockId,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: flocks
                  .map((f) => DropdownMenuItem(value: f.id, child: Text(f.displayLabel, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) {
                final f = flocks.firstWhere((f) => f.id == v);
                setState(() {
                  _flockId = v;
                  _flockName = f.displayLabel;
                });
              },
            ),
          ),
          KkField(
            label: 'Disease / Condition',
            child: DropdownButtonFormField<String>(
              value: _diseaseName,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: diseases.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (v) => setState(() => _diseaseName = v ?? _diseaseName),
            ),
          ),
          KkField(
            label: 'Affected Birds',
            child: TextFormField(
              controller: _countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'e.g. 15'),
            ),
          ),
          KkField(
            label: 'Treatment Given (optional)',
            child: TextFormField(
              controller: _treatmentCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'e.g. Corid in water for 5 days'),
            ),
          ),
          KkField(
            label: 'Notes (optional)',
            child: TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Any observations...'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
