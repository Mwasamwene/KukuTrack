import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/inventory_item_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/add_stock_sheet.dart';
import '../../widgets/forms/deduct_stock_sheet.dart';
import '../../widgets/forms/new_inventory_item_sheet.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  bool _fabExpanded = false;

  void _openSheet(Widget sheet) {
    setState(() => _fabExpanded = false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(inventoryProvider.notifier);
    ref.watch(inventoryProvider);

    final commercial = notifier.commercialFeeds;
    final local = notifier.localIngredients;
    final health = notifier.healthSupplies;
    final equipment = notifier.equipmentItems;
    final lowCount = notifier.lowStock.length;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_box_outlined),
            tooltip: 'New Item',
            onPressed: () => _openSheet(const NewInventoryItemSheet()),
          ),
          const NotifButton(),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: _buildFab(context),
      body: GestureDetector(
        onTap: () { if (_fabExpanded) setState(() => _fabExpanded = false); },
        child: ListView(
          padding: EdgeInsets.fromLTRB(context.hPad, context.r(10), context.hPad, context.r(100)),
          children: [
            if (lowCount > 0)
              Container(
                margin: EdgeInsets.only(bottom: context.r(14)),
                padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(11)),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  border: Border.all(color: AppColors.amberBorder),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: context.r(18)),
                    SizedBox(width: context.r(8)),
                    Expanded(
                      child: Text(
                        '$lowCount item${lowCount == 1 ? '' : 's'} running low or out of stock',
                        style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.amber),
                      ),
                    ),
                  ],
                ),
              ),

            _Section(title: 'Commercial Feeds', icon: Icons.grass_rounded, items: commercial, onDeduct: _openSheet),
            SizedBox(height: context.r(16)),
            _Section(title: 'Local Ingredients', icon: Icons.agriculture_rounded, items: local, onDeduct: _openSheet),
            SizedBox(height: context.r(16)),
            _Section(title: 'Health Supplies', icon: Icons.vaccines_rounded, items: health, onDeduct: _openSheet),
            SizedBox(height: context.r(16)),
            _Section(title: 'Equipment', icon: Icons.build_rounded, items: equipment, onDeduct: _openSheet),
          ],
        ),
      ),
    );
  }

  Widget _buildFab(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_fabExpanded) ...[
          _FabOption(
            label: 'Add Stock',
            icon: Icons.add_rounded,
            color: AppColors.primary,
            onTap: () => _openSheet(const AddStockSheet()),
          ),
          SizedBox(height: context.r(10)),
          _FabOption(
            label: 'Record Usage',
            icon: Icons.remove_rounded,
            color: AppColors.amber,
            onTap: () => _openSheet(const DeductStockSheet()),
          ),
          SizedBox(height: context.r(10)),
        ],
        FloatingActionButton(
          onPressed: () => setState(() => _fabExpanded = !_fabExpanded),
          backgroundColor: AppColors.primary,
          child: AnimatedRotation(
            turns: _fabExpanded ? 0.125 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.add_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class _FabOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FabOption({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: context.r(10), vertical: context.r(6)),
          decoration: BoxDecoration(
            color: AppColors.n900.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(label, style: TextStyle(fontSize: context.sp(11), color: Colors.white, fontWeight: FontWeight.w600)),
        ),
        SizedBox(width: context.r(8)),
        FloatingActionButton.small(
          heroTag: label,
          onPressed: onTap,
          backgroundColor: color,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<InventoryItemModel> items;
  final void Function(Widget) onDeduct;

  const _Section({required this.title, required this.icon, required this.items, required this.onDeduct});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: context.r(16), color: AppColors.primary),
            SizedBox(width: context.r(6)),
            Text(title,
                style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
          ],
        ),
        SizedBox(height: context.r(8)),
        ...items.map((item) => _ItemCard(item: item, onDeduct: onDeduct)),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  final InventoryItemModel item;
  final void Function(Widget) onDeduct;

  const _ItemCard({required this.item, required this.onDeduct});

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = _status(item);

    return Container(
      margin: EdgeInsets.only(bottom: context.r(8)),
      padding: EdgeInsets.all(context.r(13)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(
          color: item.isOut
              ? AppColors.redBorder
              : item.isCritical
                  ? AppColors.amberBorder
                  : AppColors.n200,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.n900)),
                    SizedBox(height: context.r(3)),
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unit}',
                              style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w800, color: AppColors.n900),
                            ),
                          ),
                        ),
                        if (item.dailyUsage > 0 && !item.isOut) ...[
                          SizedBox(width: context.r(6)),
                          Text(
                            item.daysRemaining >= 0 ? '· ~${item.daysRemaining}d left' : '· ∞',
                            style: TextStyle(fontSize: context.sp(10), color: AppColors.n400),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: context.r(2)),
                    Text(item.supplier,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
                  ],
                ),
              ),
              SizedBox(width: context.r(8)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(3)),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(statusLabel,
                        style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: statusColor)),
                  ),
                  SizedBox(height: context.r(4)),
                  Text(
                    'Min: ${item.threshold.toStringAsFixed(0)} ${item.unit}',
                    style: TextStyle(fontSize: context.sp(9), color: AppColors.n400),
                  ),
                ],
              ),
            ],
          ),

          // Action row
          SizedBox(height: context.r(8)),
          Row(
            children: [
              Expanded(
                child: _ActionBtn(
                  label: '+ Add Stock',
                  color: AppColors.primary,
                  onTap: () => onDeduct(AddStockSheet(initialItemId: item.id)),
                ),
              ),
              SizedBox(width: context.r(8)),
              Expanded(
                child: _ActionBtn(
                  label: '− Record Usage',
                  color: AppColors.amber,
                  onTap: () => onDeduct(DeductStockSheet(initialItem: item)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  (String, Color) _status(InventoryItemModel item) {
    if (item.isOut) return ('OUT', AppColors.red);
    if (item.isCritical) return ('Critical', AppColors.red);
    if (item.isLow) return ('Low', AppColors.amber);
    return ('OK', AppColors.primary);
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.r(6)),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}
