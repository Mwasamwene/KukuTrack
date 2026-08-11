import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/farm_model.dart';
import '../../core/models/flock_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/farm_provider.dart';
import '../../providers/flock_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/add_batch_sheet.dart';

final _nf2 = NumberFormat('#,##0');

class FarmsScreen extends ConsumerStatefulWidget {
  const FarmsScreen({super.key});

  @override
  ConsumerState<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends ConsumerState<FarmsScreen> {
  bool _showClosed = false;

  void _openSheet(Widget sheet) {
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
    final farms = ref.watch(farmProvider);
    final flocks = ref.watch(flockProvider);
    final activeFlocks = flocks.where((f) => f.status == 'active').toList();
    final closedFlocks = flocks.where((f) => f.status == 'closed').toList();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Farms & Batches'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(context.hPad, context.r(10), context.hPad, context.bottomPad),
        children: [
          Text('Your Farms',
              style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
          SizedBox(height: context.r(10)),
          if (farms.isEmpty)
            Container(
              padding: EdgeInsets.all(context.r(16)),
              decoration: BoxDecoration(color: AppColors.n100, borderRadius: BorderRadius.circular(12)),
              child: Center(
                child: Text('No farms yet. Create a farm on the web portal, then sync to see it here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.n400, fontSize: context.sp(12))),
              ),
            )
          else
            ...farms.map((farm) => _FarmCard(
                  farm: farm,
                  birds: flocks.where((f) => f.farmId == farm.id && f.status == 'active').fold(0, (sum, f) => sum + f.currentCount),
                  batches: flocks.where((f) => f.farmId == farm.id && f.status == 'active').length,
                  onAddBatch: () => _openSheet(const AddBatchSheet()),
                )),
          SizedBox(height: context.r(16)),

          Text('Active Houses',
              style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
          SizedBox(height: context.r(10)),
          if (activeFlocks.isEmpty)
            Container(
              padding: EdgeInsets.all(context.r(16)),
              decoration: BoxDecoration(color: AppColors.n100, borderRadius: BorderRadius.circular(12)),
              child: Center(
                child: Text('No active batches. Add one above.',
                    style: TextStyle(color: AppColors.n400, fontSize: context.sp(12))),
              ),
            )
          else
            ...activeFlocks.map((f) => _HouseTile(
                  flock: f,
                  onEdit: () => _openSheet(AddBatchSheet(flock: f)),
                  onArchive: () => _confirmArchive(context, f),
                )),

          if (closedFlocks.isNotEmpty) ...[
            SizedBox(height: context.r(16)),
            GestureDetector(
              onTap: () => setState(() => _showClosed = !_showClosed),
              child: Row(
                children: [
                  Text('Closed Batches (${closedFlocks.length})',
                      style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w600, color: AppColors.n500)),
                  const Spacer(),
                  Icon(_showClosed ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.n400, size: 20),
                ],
              ),
            ),
            if (_showClosed) ...[
              SizedBox(height: context.r(8)),
              ...closedFlocks.map((f) => _HouseTile(
                    flock: f,
                    onEdit: () => _openSheet(AddBatchSheet(flock: f)),
                    onArchive: null,
                  )),
            ],
          ],
        ],
      ),
    );
  }

  void _confirmArchive(BuildContext context, FlockModel flock) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Batch Life?'),
        content: Text(
          'Archive "${flock.houseName}" (${flock.batchNumber})?\n\n'
          'All records are kept — the batch will be moved to Closed Batches.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(flockProvider.notifier).update(
                    flock.copyWith(status: 'closed'),
                  );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }
}

class _FarmCard extends StatelessWidget {
  final FarmModel farm;
  final int birds;
  final int batches;
  final VoidCallback onAddBatch;

  const _FarmCard({required this.farm, required this.birds, required this.batches, required this.onAddBatch});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: context.r(10)),
      padding: EdgeInsets.all(context.r(14)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.n100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 1))],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(farm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
                    const SizedBox(height: 2),
                    Text('📍 ${farm.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(11), color: AppColors.n400)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.n300),
            ],
          ),
          SizedBox(height: context.r(12)),
          Row(
            children: [
              _Stat('Birds', _nf2.format(birds), context),
              SizedBox(width: context.r(24)),
              _Stat('Batches', '$batches', context),
              const Spacer(),
              GestureDetector(
                onTap: onAddBatch,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: context.r(10), vertical: context.r(5)),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('+ Add batch',
                      style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final BuildContext ctx;
  const _Stat(this.label, this.value, this.ctx);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: TextStyle(fontSize: ctx.sp(18), fontWeight: FontWeight.w800, color: AppColors.n900)),
        ),
        Text(label, style: TextStyle(fontSize: ctx.sp(10), color: AppColors.n400)),
      ],
    );
  }
}

class _HouseTile extends StatelessWidget {
  final FlockModel flock;
  final VoidCallback onEdit;
  final VoidCallback? onArchive;

  const _HouseTile({required this.flock, required this.onEdit, required this.onArchive});

  @override
  Widget build(BuildContext context) {
    final isClosed = flock.status == 'closed';
    final (emoji, bg) = switch (flock.birdType) {
      'layer' => ('🥚', AppColors.amberBg),
      'kienyeji' || 'improved' => ('🐓', AppColors.blueBg),
      _ => ('🐔', AppColors.primaryBg),
    };
    final tileSize = context.r(38);

    return Container(
      margin: EdgeInsets.only(bottom: context.r(8)),
      padding: EdgeInsets.symmetric(horizontal: context.r(12), vertical: context.r(11)),
      decoration: BoxDecoration(
        color: isClosed ? AppColors.n100 : AppColors.white,
        border: Border.all(color: AppColors.n100),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: tileSize,
            height: tileSize,
            decoration: BoxDecoration(
              color: isClosed ? AppColors.n200 : bg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(emoji,
                  style: TextStyle(fontSize: context.sp(18), color: isClosed ? null : null)),
            ),
          ),
          SizedBox(width: context.r(11)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('${flock.houseName} · ${flock.farmName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: context.sp(12),
                              fontWeight: FontWeight.w600,
                              color: isClosed ? AppColors.n400 : AppColors.n900)),
                    ),
                    if (isClosed)
                      Container(
                        margin: EdgeInsets.only(left: context.r(6)),
                        padding: EdgeInsets.symmetric(horizontal: context.r(6), vertical: context.r(1)),
                        decoration: BoxDecoration(
                          color: AppColors.n300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('Closed',
                            style: TextStyle(
                                fontSize: context.sp(9), fontWeight: FontWeight.w700, color: AppColors.white)),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${flock.birdTypeLabel} · ${_nf2.format(flock.currentCount)}/${_nf2.format(flock.initialCount)} birds',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: context.sp(10), color: AppColors.n500)),
              ],
            ),
          ),
          SizedBox(width: context.r(4)),
          Container(
            padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(2)),
            decoration: BoxDecoration(color: AppColors.n100, borderRadius: BorderRadius.circular(5)),
            child: Text(flock.batchNumber,
                style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: AppColors.n500)),
          ),
          SizedBox(width: context.r(4)),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, size: context.r(18), color: AppColors.n400),
            padding: EdgeInsets.zero,
            onSelected: (v) {
              if (v == 'edit') onEdit();
              if (v == 'archive') onArchive?.call();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 8), Text('Edit')])),
              if (!isClosed)
                const PopupMenuItem(
                  value: 'archive',
                  child: Row(children: [
                    Icon(Icons.archive_outlined, size: 18, color: AppColors.red),
                    SizedBox(width: 8),
                    Text('Archive (End of Life)', style: TextStyle(color: AppColors.red)),
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
