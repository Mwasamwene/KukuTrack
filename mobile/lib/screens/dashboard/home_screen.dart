import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/egg_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/mortality_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/weight_provider.dart';
import '../../widgets/alert_banner.dart';
import '../../widgets/kk_line_chart.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/forms/add_batch_sheet.dart';
import '../../widgets/forms/record_eggs_sheet.dart';
import '../../widgets/forms/record_feed_sheet.dart';
import '../../widgets/forms/record_mortality_sheet.dart';
import '../../widgets/forms/record_sale_sheet.dart';

final _nf = NumberFormat('#,##0');

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _trendTab = 'Broiler';
  bool _trendTabInitialized = false;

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
    final flocks = ref.watch(flockProvider);
    ref.watch(taskProvider); // watch for reactivity
    final taskNotifier = ref.read(taskProvider.notifier);
    final mortality = ref.watch(mortalityProvider);
    final inventory = ref.watch(inventoryProvider);
    final invNotifier = ref.read(inventoryProvider.notifier);
    final eggs = ref.watch(eggProvider);
    final allWeights = ref.watch(weightProvider);
    final overdueHealth = ref.watch(healthProvider).where((e) => e.isOverdue).toList();

    // Active flocks only
    final activeFlocks = flocks.where((f) => f.status == 'active').toList();
    final broilerFlocks = activeFlocks.where((f) => f.birdType == 'broiler').toList();
    final layerFlocks = activeFlocks.where((f) => f.birdType == 'layer').toList();
    final kienyejiFlocks = activeFlocks.where((f) => f.birdType == 'kienyeji' || f.birdType == 'improved').toList();

    final totalBirds = activeFlocks.fold(0, (sum, f) => sum + f.currentCount);
    final activeBatches = activeFlocks.length;
    final broilerBatches = broilerFlocks.length;
    final layerBatches = layerFlocks.length;
    final kienyejiBatches = kienyejiFlocks.length;

    if (!_trendTabInitialized && activeFlocks.isNotEmpty) {
      _trendTabInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (broilerBatches > 0) {
          setState(() => _trendTab = 'Broiler');
        } else if (layerBatches > 0) {
          setState(() => _trendTab = 'Layer');
        } else if (kienyejiBatches > 0) {
          setState(() => _trendTab = 'Kienyeji');
        }
      });
    }

    final tasksCompleted = taskNotifier.completedCount;
    final tasksTotal = taskNotifier.totalCount;

    final now = DateTime.now();
    final mortalityToday = mortality
        .where((m) => m.date.year == now.year && m.date.month == now.month && m.date.day == now.day)
        .fold(0, (sum, m) => sum + m.count);
    final todayEggs = eggs.where((e) =>
        e.date.year == now.year && e.date.month == now.month && e.date.day == now.day).toList();
    final goodEggsToday = todayEggs.fold(0, (sum, e) => sum + e.goodEggs);
    final brokenEggsToday = todayEggs.fold(0, (sum, e) => sum + e.brokenEggs);

    // Feed stock
    final feedItems = inventory
        .where((i) => i.category == 'commercial_feed' || i.category == 'local_ingredient')
        .toList();
    final feedKg = feedItems.fold(0.0, (sum, i) => sum + i.quantity);

    // Days remaining: minimum across feed items with dailyUsage set
    final feedsWithUsage = feedItems.where((i) => i.dailyUsage > 0).toList();
    int minDaysRemaining = -1;
    if (feedsWithUsage.isNotEmpty) {
      minDaysRemaining = feedsWithUsage
          .map((i) => i.daysRemaining)
          .reduce((a, b) => a < b ? a : b);
    }

    final lowStockItems = invNotifier.lowStock;

    // Broiler weight chart
    final firstBroilerId = broilerFlocks.isNotEmpty ? broilerFlocks.first.id : '';
    final broilerWeights = allWeights
        .where((w) => w.flockId == firstBroilerId)
        .toList()
      ..sort((a, b) => a.week.compareTo(b.week));
    final broilerSpots = List.generate(
        broilerWeights.length, (i) => FlSpot(i.toDouble(), broilerWeights[i].avgWeightGrams));
    final broilerLabels = broilerWeights.map((w) => 'W${w.week}').toList();

    // Layer egg chart — actual day names
    final layerSpots = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final total = eggs
          .where((e) => e.date.year == d.year && e.date.month == d.month && e.date.day == d.day)
          .fold(0, (sum, e) => sum + e.totalEggs);
      return FlSpot(i.toDouble(), total.toDouble());
    });
    final layerLabels = List.generate(
        7, (i) => DateFormat('E').format(now.subtract(Duration(days: 6 - i))));

    // Kienyeji survival chart
    final List<FlSpot> kienyejiSpots;
    final List<String> kienyejiLabels;
    if (kienyejiFlocks.isEmpty) {
      kienyejiSpots = [];
      kienyejiLabels = [];
    } else {
      final totalInitial = kienyejiFlocks.fold(0, (sum, f) => sum + f.initialCount);
      kienyejiSpots = List.generate(6, (i) {
        final weekEnd = now.subtract(Duration(days: (5 - i) * 7));
        final deaths = mortality
            .where((m) => kienyejiFlocks.any((f) => f.id == m.flockId) && m.date.isBefore(weekEnd))
            .fold(0, (sum, m) => sum + m.count);
        final rate = totalInitial > 0
            ? ((totalInitial - deaths) / totalInitial * 100).clamp(0.0, 100.0)
            : 0.0;
        return FlSpot(i.toDouble(), rate);
      });
      kienyejiLabels = List.generate(6, (i) => 'W${i + 1}');
    }

    final trendData = {
      'Broiler': (color: AppColors.primary, spots: broilerSpots, labels: broilerLabels, desc: 'Broiler Weight (g)'),
      'Layer': (color: AppColors.amber, spots: layerSpots, labels: layerLabels, desc: 'Egg Production (eggs/day)'),
      'Kienyeji': (color: AppColors.blue, spots: kienyejiSpots.toList(), labels: kienyejiLabels, desc: 'Kienyeji Flock Survival %'),
    };
    final tr = trendData[_trendTab]!;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(context.hPad, context.r(10), context.hPad, context.bottomPad),
        children: [
          // Stat cards — IntrinsicHeight ensures both cards in a row match the taller one
          IntrinsicHeight(
            child: Row(children: [
              Expanded(child: StatCard(
                label: 'Total Birds',
                value: _nf.format(totalBirds),
                sub: 'Broiler $broilerBatches · Layer $layerBatches · K $kienyejiBatches',
                variant: StatVariant.green,
                icon: Icons.egg_alt_rounded,
              )),
              SizedBox(width: context.r(10)),
              Expanded(child: StatCard(
                label: 'Active Batches',
                value: '$activeBatches',
                sub: '$broilerBatches broiler · $layerBatches layer',
                icon: Icons.home_work_rounded,
              )),
            ]),
          ),
          SizedBox(height: context.r(10)),
          IntrinsicHeight(
            child: Row(children: [
              Expanded(child: StatCard(
                label: "Today's Tasks",
                value: '$tasksCompleted/$tasksTotal',
                sub: '${tasksTotal - tasksCompleted} pending',
                variant: StatVariant.amber,
                icon: Icons.task_alt_rounded,
              )),
              SizedBox(width: context.r(10)),
              Expanded(child: StatCard(
                label: 'Mortality Today',
                value: '$mortalityToday',
                sub: 'birds lost today',
                variant: mortalityToday > 0 ? StatVariant.red : StatVariant.plain,
                icon: Icons.monitor_heart_rounded,
              )),
            ]),
          ),
          SizedBox(height: context.r(10)),
          IntrinsicHeight(
            child: Row(children: [
              Expanded(child: StatCard(
                label: 'Feed Stock',
                value: '${feedKg.toStringAsFixed(0)} kg',
                sub: minDaysRemaining >= 0
                    ? '~$minDaysRemaining days remaining'
                    : 'Set daily usage to estimate',
                icon: Icons.grass_rounded,
              )),
              SizedBox(width: context.r(10)),
              Expanded(child: StatCard(
                label: 'Eggs Today',
                value: '${goodEggsToday + brokenEggsToday}',
                sub: '$goodEggsToday good · $brokenEggsToday broken',
                icon: Icons.egg_outlined,
              )),
            ]),
          ),
          SizedBox(height: context.r(16)),

          // Quick Actions
          Text('Quick Actions',
              style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
          SizedBox(height: context.r(10)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickAction(emoji: '🐣', label: 'Add\nBatch', bg: AppColors.primaryBg, onTap: () => _openSheet(const AddBatchSheet())),
                _QuickAction(emoji: '🌾', label: 'Record\nFeed', bg: const Color(0xFFFEF3C7), onTap: () => _openSheet(const RecordFeedSheet())),
                _QuickAction(emoji: '💀', label: 'Mortality', bg: AppColors.redBg, onTap: () => _openSheet(const RecordMortalitySheet())),
                _QuickAction(emoji: '🥚', label: 'Collect\nEggs', bg: const Color(0xFFFEF3C7), onTap: () => _openSheet(const RecordEggsSheet())),
                _QuickAction(emoji: '💰', label: 'Record\nSale', bg: AppColors.primaryBg, onTap: () => _openSheet(const RecordSaleSheet())),
              ],
            ),
          ),
          SizedBox(height: context.r(20)),

          // Trends
          Text('Trends',
              style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
          SizedBox(height: context.r(10)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Broiler', 'Layer', 'Kienyeji'].map((tab) {
                final sel = _trendTab == tab;
                return GestureDetector(
                  onTap: () => setState(() => _trendTab = tab),
                  child: Container(
                    margin: EdgeInsets.only(right: context.r(6)),
                    padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(6)),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : AppColors.n100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(tab,
                        style: TextStyle(
                            fontSize: context.sp(12),
                            fontWeight: FontWeight.w600,
                            color: sel ? AppColors.white : AppColors.n500)),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: context.r(10)),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.n100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(context.r(12), context.r(8), context.r(12), context.r(2)),
                  child: Text(tr.desc,
                      style: TextStyle(
                          fontSize: context.sp(11), color: AppColors.n500, fontWeight: FontWeight.w500)),
                ),
                tr.spots.isEmpty
                    ? Padding(
                        padding: EdgeInsets.all(context.r(24)),
                        child: Center(
                          child: Text('No data yet',
                              style: TextStyle(color: AppColors.n400, fontSize: context.sp(13))),
                        ),
                      )
                    : KkLineChart(
                        spots: tr.spots,
                        color: tr.color,
                        labels: tr.labels,
                        height: context.r(100),
                      ),
              ],
            ),
          ),
          SizedBox(height: context.r(20)),

          // Alerts
          Row(
            children: [
              Text('Active Alerts',
                  style: TextStyle(
                      fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
              const Spacer(),
              if (overdueHealth.isEmpty && lowStockItems.isEmpty)
                Text('All clear ✓',
                    style: TextStyle(
                        fontSize: context.sp(12), color: AppColors.primary, fontWeight: FontWeight.w500)),
            ],
          ),
          SizedBox(height: context.r(10)),
          ...overdueHealth.take(2).map((e) => AlertBanner(
                icon: Icons.warning_amber_rounded,
                title: '${e.name} overdue',
                sub: e.flockName,
                tag: 'Urgent',
              )),
          ...lowStockItems.take(2).map((i) => AlertBanner.warning(
                icon: Icons.bolt_rounded,
                title: '${i.name} stock low',
                sub: '${i.quantity.toStringAsFixed(0)} ${i.unit} remaining',
                tag: i.daysRemaining >= 0 ? '~${i.daysRemaining} days left' : null,
              )),
          if (overdueHealth.isEmpty && lowStockItems.isEmpty)
            Container(
              padding: EdgeInsets.all(context.r(16)),
              decoration: BoxDecoration(color: AppColors.n100, borderRadius: BorderRadius.circular(12)),
              child: Center(
                  child: Text('No active alerts',
                      style: TextStyle(color: AppColors.n400, fontSize: context.sp(13)))),
            ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String emoji, label;
  final Color bg;
  final VoidCallback onTap;

  const _QuickAction({required this.emoji, required this.label, required this.bg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final boxSize = context.r(46);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: context.r(58),
        margin: EdgeInsets.only(right: context.r(10)),
        child: Column(
          children: [
            Container(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(emoji, style: TextStyle(fontSize: context.sp(20)))),
            ),
            SizedBox(height: context.r(5)),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.sp(9),
                    color: AppColors.n500,
                    fontWeight: FontWeight.w500,
                    height: 1.3)),
          ],
        ),
      ),
    );
  }
}
