import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/expenditure_model.dart';
import '../../core/models/feed_log_model.dart';
import '../../core/models/flock_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/expenditure_provider.dart';
import '../../providers/feed_log_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/task_provider.dart';
import '../kk_sheet.dart';

/// Loose keyword match between a feed item's name and a flock's bird type —
/// there's no explicit tagging linking feed items to bird types, so this is
/// a soft heuristic to catch obvious mismatches (e.g. Layer Mash picked for
/// a broiler batch), not a strict rule. Generic stage names (chick/starter/
/// grower) are assumed to apply to any young bird type.
bool _feedMatchesBirdType(String itemName, String birdType) {
  final name = itemName.toLowerCase();
  final type = birdType.toLowerCase();
  if (name.contains(type)) return true;
  if (type == 'improved' && name.contains('kienyeji')) return true;
  const genericStages = ['chick', 'starter', 'grower', 'finisher'];
  return genericStages.any((s) => name.contains(s));
}

Future<bool> _confirm(BuildContext context, {required String title, required String message}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continue')),
      ],
    ),
  );
  return result ?? false;
}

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

  bool _fedOnDate(List<FeedLogModel> logs, String flockId, DateTime day) {
    return logs.any((l) =>
        l.flockId == flockId && l.date.year == day.year && l.date.month == day.month && l.date.day == day.day);
  }

  /// Whether a "Feed ... [house]" task for this date is still pending —
  /// tasks aren't linked to a flock by id, so this matches on the house name
  /// appearing in the task name (the same convention the age-based task
  /// generator uses, e.g. "Feed broilers · House A").
  bool _hasPendingFeedTask(FlockModel flock, DateTime day) {
    final houseKey = flock.houseName.trim().toLowerCase();
    if (houseKey.isEmpty) return false;
    return ref.read(taskProvider).any((t) =>
        !t.isDone &&
        t.date.year == day.year && t.date.month == day.month && t.date.day == day.day &&
        t.name.toLowerCase().contains('feed') &&
        t.name.toLowerCase().contains(houseKey));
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

    if (!_feedMatchesBirdType(item.name, flock.birdType)) {
      final ok = await _confirm(
        context,
        title: 'Feed may not match batch',
        message: '"${item.name}" doesn\'t look like feed for ${flock.birdTypeLabel} birds '
            '(${flock.displayLabel}). Continue anyway?',
      );
      if (!ok || !mounted) return;
    }

    final alreadyFed = _fedOnDate(ref.read(feedLogProvider), flock.id, _date);
    if (alreadyFed && !_hasPendingFeedTask(flock, _date)) {
      final ok = await _confirm(
        context,
        title: 'Already recorded',
        message: 'Feed has already been recorded for ${flock.displayLabel} on this date. Record again?',
      );
      if (!ok || !mounted) return;
    }

    // Deduct from inventory stock — locally for instant UI feedback, and via
    // a 'removed' ledger entry so the deduction actually reaches the server
    // (PUT /inventory/:id ignores currentQty; without this the deduction
    // would get silently overwritten back to the un-deducted amount on the
    // next sync's pull).
    await invNotifier.deductStock(_itemId!, amount);
    await ref.read(expenditureProvider.notifier).add(ExpenditureModel(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          category: item.expenditureCategoryLabel,
          description: '${item.name} — ${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 1)} ${item.unit} fed to ${flock.displayLabel}',
          amount: 0,
          quantity: amount,
          date: _date,
          itemId: item.id,
          itemName: item.name,
          appliesToInventory: true,
          action: 'removed',
        ));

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
