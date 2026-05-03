import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

class LookupManagerSheet extends ConsumerStatefulWidget {
  final String lookupKey;
  final String title;

  const LookupManagerSheet({
    super.key,
    required this.lookupKey,
    required this.title,
  });

  @override
  ConsumerState<LookupManagerSheet> createState() => _LookupManagerSheetState();
}

class _LookupManagerSheetState extends ConsumerState<LookupManagerSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final value = _ctrl.text.trim();
    if (value.isEmpty) return;
    await ref.read(lookupsProvider.notifier).addItem(widget.lookupKey, value);
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(lookupsProvider)[widget.lookupKey] ?? [];
    final notifier = ref.read(lookupsProvider.notifier);

    return KkSheet(
      title: widget.title,
      saveLabel: 'Done',
      onSave: () => Navigator.pop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Items',
            style: TextStyle(
              fontSize: context.sp(11),
              fontWeight: FontWeight.w700,
              color: AppColors.n500,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: context.r(8)),

          ...items.map((item) {
            final isLocked = notifier.isDefault(widget.lookupKey, item);
            return Container(
              margin: EdgeInsets.only(bottom: context.r(6)),
              padding: EdgeInsets.symmetric(horizontal: context.r(13), vertical: context.r(11)),
              decoration: BoxDecoration(
                color: isLocked ? AppColors.n100 : AppColors.primaryBg,
                border: Border.all(
                  color: isLocked ? AppColors.n200 : AppColors.primary.withOpacity(0.3),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    isLocked ? Icons.lock_outline_rounded : Icons.label_outline_rounded,
                    size: context.r(15),
                    color: isLocked ? AppColors.n400 : AppColors.primary,
                  ),
                  SizedBox(width: context.r(10)),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: context.sp(13),
                        color: isLocked ? AppColors.n500 : AppColors.n900,
                        fontWeight: isLocked ? FontWeight.w400 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!isLocked)
                    GestureDetector(
                      onTap: () => notifier.removeItem(widget.lookupKey, item),
                      child: Icon(Icons.close_rounded, size: context.r(18), color: AppColors.n400),
                    )
                  else
                    Icon(Icons.lock_outline_rounded, size: context.r(14), color: AppColors.n300),
                ],
              ),
            );
          }),

          SizedBox(height: context.r(14)),
          Text(
            'Add New Item',
            style: TextStyle(
              fontSize: context.sp(11),
              fontWeight: FontWeight.w700,
              color: AppColors.n500,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: context.r(8)),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _ctrl,
                  decoration: const InputDecoration(hintText: 'Type and tap Add...'),
                  onFieldSubmitted: (_) => _add(),
                ),
              ),
              SizedBox(width: context.r(10)),
              GestureDetector(
                onTap: _add,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: context.r(18), vertical: context.r(13)),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Add',
                    style: TextStyle(
                      fontSize: context.sp(13),
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.r(6)),
          if (!notifier.isEditable(widget.lookupKey))
            Text(
              'Locked items (default) cannot be removed.',
              style: TextStyle(fontSize: context.sp(10), color: AppColors.n400),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
