import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/farm_model.dart';
import '../../providers/farm_provider.dart';
import '../kk_sheet.dart';

class AddFarmSheet extends ConsumerStatefulWidget {
  const AddFarmSheet({super.key});

  @override
  ConsumerState<AddFarmSheet> createState() => _AddFarmSheetState();
}

class _AddFarmSheetState extends ConsumerState<AddFarmSheet> {
  final _nameCtrl = TextEditingController();
  final _locCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final farm = FarmModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      location: _locCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      ownerId: 'u1',
    );
    await ref.read(farmProvider.notifier).add(farm);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return KkSheet(
      title: 'Add Farm',
      saveLabel: 'Create Farm',
      onSave: _save,
      child: Column(
        children: [
          KkField(
            label: 'Farm Name',
            child: TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'e.g. My Poultry Farm'),
            ),
          ),
          KkField(
            label: 'Location',
            child: TextFormField(
              controller: _locCtrl,
              decoration: const InputDecoration(hintText: 'Town / County'),
            ),
          ),
          KkField(
            label: 'Contact Phone',
            child: TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: '+255 700 000 000'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
