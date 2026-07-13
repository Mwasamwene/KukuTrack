import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/feed_log_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/feed_log_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/inventory_provider.dart';
import '../kk_sheet.dart';

class RecordFeedSheet extends ConsumerStatefulWidget {
  const RecordFeedSheet({super.key});

  @override
  ConsumerState<RecordFeedSheet> createState() => _RecordFeedSheetState();
}

class _RecordFeedSheetState extends ConsumerState<RecordFeedSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _itemId;
  String? _flockId;
  final _amountCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_itemId == null || _flockId == null) return;
    final amount = double.tryParse(_amountCtrl.text) ?? 0;
    if (amount <= 0) return;

    final invNotifier = ref.read(inventoryProvider.notifier);
    final item = ref.read(inventoryProvider).firstWhere((i) => i.id == _itemId);
    final flocks = ref.read(flockProvider);
    final flock = flocks.firstWhere((f) => f.id == _flockId);

    // Deduct from inventory stock
    await invNotifier.deductStock(_itemId!, amount);

    // Save feed log record
    final log = FeedLogModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      feedType: item.name,
      flockId: flock.id,
      flockName: flock.displayLabel,
      amountKg: amount,
      date: _date,
    );
    await ref.read(feedLogProvider.notifier).add(log);

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(inventoryProvider);
    final feedItems = inventory.where((i) => i.category == 'feed').toList();
    final flocks = ref.watch(flockProvider).where((f) => f.status == 'active').toList();

    if (_itemId == null && feedItems.isNotEmpty) {
      _itemId = feedItems.first.id;
    }
    if (_flockId == null && flocks.isNotEmpty) {
      _flockId = flocks.first.id;
    }

    final selectedItem = feedItems.where((i) => i.id == _itemId).isNotEmpty
        ? feedItems.firstWhere((i) => i.id == _itemId)
        : null;

    return KkSheet(
      title: 'Record Feed Usage',
      saveLabel: 'Save & Deduct Stock',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
        children: [
          if (feedItems.isEmpty)
            Container(
              padding: EdgeInsets.all(context.r(14)),
              margin: EdgeInsets.only(bottom: context.r(12)),
              decoration: BoxDecoration(
                color: AppColors.amberBg,
                border: Border.all(color: AppColors.amberBorder),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'No feed items in inventory. Add feed items in the Inventory screen first.',
                style: TextStyle(fontSize: context.sp(12), color: AppColors.amber),
              ),
            ),

          KkField(
            label: 'Feed / Item',
            child: feedItems.isEmpty
                ? const InputDecorator(
                    decoration: InputDecoration(),
                    child: Text('No items available', style: TextStyle(color: AppColors.n400)),
                  )
                : DropdownButtonFormField<String>(
                    value: _itemId,
                    decoration: const InputDecoration(),
                    isExpanded: true,
                    items: feedItems.map((i) => DropdownMenuItem(
                      value: i.id,
                      child: Row(
                        children: [
                          Expanded(child: Text(i.name, overflow: TextOverflow.ellipsis)),
                          Text(
                            '${i.quantity.toStringAsFixed(i.quantity % 1 == 0 ? 0 : 1)} ${i.unit}',
                            style: TextStyle(fontSize: context.sp(10), color: i.isOut ? AppColors.red : AppColors.n400),
                          ),
                        ],
                      ),
                    )).toList(),
                    onChanged: (v) => setState(() => _itemId = v),
                  ),
          ),

          KkField(
            label: 'Batch',
            child: flocks.isEmpty
                ? const InputDecorator(
                    decoration: InputDecoration(),
                    child: Text('No active batches', style: TextStyle(color: AppColors.n400)),
                  )
                : DropdownButtonFormField<String>(
                    value: _flockId,
                    decoration: const InputDecoration(),
                    isExpanded: true,
                    items: flocks
                        .map((f) => DropdownMenuItem(value: f.id, child: Text(f.displayLabel, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => _flockId = v),
                  ),
          ),

          KkField(
            label: 'Amount Used',
            child: TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 25',
                suffixText: selectedItem?.unit ?? 'kg',
                helperText: selectedItem != null && !selectedItem.isOut
                    ? 'Available: ${selectedItem.quantity.toStringAsFixed(selectedItem.quantity % 1 == 0 ? 0 : 1)} ${selectedItem.unit}'
                    : selectedItem?.isOut == true ? 'Out of stock' : null,
                helperStyle: TextStyle(
                  color: selectedItem?.isOut == true ? AppColors.red : AppColors.n400,
                ),
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final val = double.tryParse(v ?? '') ?? 0;
                if (val <= 0) return 'Required';
                if (selectedItem == null) return null;
                if (val > selectedItem.quantity) {
                  return selectedItem.isOut
                      ? 'No stock available'
                      : 'Only ${selectedItem.quantity.toStringAsFixed(selectedItem.quantity % 1 == 0 ? 0 : 1)} ${selectedItem.unit} available';
                }
                return null;
              },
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
      ),
    );
  }
}
