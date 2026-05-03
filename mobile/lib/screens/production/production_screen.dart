import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/egg_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/mortality_provider.dart';
import '../../core/models/weight_record_model.dart';
import '../../providers/weight_provider.dart';
import '../../widgets/kk_line_chart.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/record_eggs_sheet.dart';
import '../../widgets/forms/record_mortality_sheet.dart';
import '../../widgets/forms/record_weight_sheet.dart';

final _nf = NumberFormat('#,##0');

class ProductionScreen extends ConsumerStatefulWidget {
  const ProductionScreen({super.key});

  @override
  ConsumerState<ProductionScreen> createState() => _ProductionScreenState();
}

class _ProductionScreenState extends ConsumerState<ProductionScreen> {
  int _tab = 0;

  static const _tabs = ['Broilers', 'Layers', 'Kienyeji'];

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
    final eggs = ref.watch(eggProvider);
    final mortalityNotifier = ref.read(mortalityProvider.notifier);
    ref.watch(weightProvider); // subscribe so chart rebuilds when a weight is saved
    final weightNotifier = ref.read(weightProvider.notifier);

    final broilerFlocks = flocks.where((f) => f.birdType == 'broiler' && f.status == 'active').toList();
    final layerFlocks = flocks.where((f) => f.birdType == 'layer' && f.status == 'active').toList();
    final kienyejiFlocks = flocks.where((f) => (f.birdType == 'kienyeji' || f.birdType == 'improved') && f.status == 'active').toList();

    final broilerBirds = broilerFlocks.fold(0, (sum, f) => sum + f.currentCount);
    final layerBirds = layerFlocks.fold(0, (sum, f) => sum + f.currentCount);
    final kienyejiBirds = kienyejiFlocks.fold(0, (sum, f) => sum + f.currentCount);

    final eggNotifier = ref.read(eggProvider.notifier);
    final eggsToday = eggNotifier.todayTotal;
    final mortality = ref.watch(mortalityProvider);

    final chartFlockId = broilerFlocks.firstOrNull?.id ?? '';
    final weights = weightNotifier.forFlock(chartFlockId);
    final broilerSpots = List.generate(weights.length, (i) => FlSpot(i.toDouble(), weights[i].avgWeightGrams));
    final broilerLabels = weights.map((w) => 'W${w.week}').toList();
    final allBroilerWeights = broilerFlocks.expand((f) => weightNotifier.forFlock(f.id)).toList();
    final latestBroilerWeight = allBroilerWeights.isNotEmpty
        ? allBroilerWeights.reduce((a, b) => a.week > b.week ? a : b)
        : null;
    final broilerAvgWeight = latestBroilerWeight != null
        ? '${(latestBroilerWeight.avgWeightGrams / 1000).toStringAsFixed(2)} kg'
        : '—';

    final now = DateTime.now();

    final broilerMortalityToday = mortality
        .where((m) =>
            broilerFlocks.any((f) => f.id == m.flockId) &&
            m.date.year == now.year &&
            m.date.month == now.month &&
            m.date.day == now.day)
        .fold(0, (sum, m) => sum + m.count);

    // Yesterday's layer eggs for comparison
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final eggsYesterday = eggs
        .where((e) => e.date.year == yesterday.year && e.date.month == yesterday.month && e.date.day == yesterday.day)
        .fold(0, (sum, e) => sum + e.totalEggs);

    final layerSpots = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final total = eggs
          .where((e) => e.date.year == d.year && e.date.month == d.month && e.date.day == d.day)
          .fold(0, (sum, e) => sum + e.totalEggs);
      return FlSpot(i.toDouble(), total.toDouble());
    });
    final layerLabels = List.generate(7, (i) => DateFormat('E').format(now.subtract(Duration(days: 6 - i))));

    final kienyejiTotal = kienyejiFlocks.fold(0, (sum, f) => sum + f.initialCount);
    final kienyejiEggsToday = eggs.where((e) {
      return kienyejiFlocks.any((f) => f.id == e.flockId) &&
          e.date.year == now.year && e.date.month == now.month && e.date.day == now.day;
    }).fold(0, (sum, e) => sum + e.totalEggs);
    final kienyejiDeaths = mortality
        .where((m) => kienyejiFlocks.any((f) => f.id == m.flockId))
        .fold(0, (sum, m) => sum + m.count);
    final kienyejiSurvivalLabel = kienyejiTotal > 0
        ? '${((kienyejiTotal - kienyejiDeaths) / kienyejiTotal * 100).clamp(0.0, 100.0).toStringAsFixed(1)}%'
        : '—';
    final List<FlSpot> kienyejiSpots;
    final List<String> kienyejiLabels;
    if (kienyejiFlocks.isEmpty) {
      kienyejiSpots = [];
      kienyejiLabels = ['—'];
    } else {
      kienyejiSpots = List.generate(6, (i) {
        final weekEnd = now.subtract(Duration(days: (5 - i) * 7));
        final deaths = mortality
            .where((m) => kienyejiFlocks.any((f) => f.id == m.flockId) && m.date.isBefore(weekEnd))
            .fold(0, (sum, m) => sum + m.count);
        final rate = kienyejiTotal > 0
            ? ((kienyejiTotal - deaths) / kienyejiTotal * 100).clamp(0.0, 100.0)
            : 0.0;
        return FlSpot(i.toDouble(), rate);
      });
      kienyejiLabels = List.generate(6, (i) => 'W${i + 1}');
    }

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Production'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          // Tab bar
          Container(
            color: AppColors.white,
            padding: EdgeInsets.fromLTRB(context.hPad, context.r(4), context.hPad, context.r(12)),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final sel = _tab == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = i),
                    child: Container(
                      margin: EdgeInsets.only(right: i < _tabs.length - 1 ? context.r(6) : 0),
                      padding: EdgeInsets.symmetric(vertical: context.r(8)),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.n100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _tabs[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.sp(13),
                          fontWeight: FontWeight.w600,
                          color: sel ? AppColors.white : AppColors.n500,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const Divider(height: 1, color: AppColors.n100),

          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _BroilersTab(
                  birds: broilerBirds,
                  batches: broilerFlocks.length,
                  hasFlocks: broilerFlocks.isNotEmpty,
                  mortality: broilerMortalityToday,
                  avgWeight: broilerAvgWeight,
                  recordedWeights: weights,
                  spots: broilerSpots,
                  labels: broilerLabels.isEmpty ? ['—'] : broilerLabels,
                  onWeight: () => _openSheet(const RecordWeightSheet()),
                  onMortality: () => _openSheet(const RecordMortalitySheet()),
                ),
                _LayersTab(
                  birds: layerBirds,
                  batches: layerFlocks.length,
                  hasFlocks: layerFlocks.isNotEmpty,
                  eggsToday: eggsToday,
                  eggsYesterday: eggsYesterday,
                  spots: layerSpots,
                  labels: layerLabels,
                  onEggs: () => _openSheet(const RecordEggsSheet()),
                  onMortality: () => _openSheet(const RecordMortalitySheet()),
                ),
                _KienyejiTab(
                  birds: kienyejiBirds,
                  batches: kienyejiFlocks.length,
                  hasFlocks: kienyejiFlocks.isNotEmpty,
                  survivalRate: kienyejiSurvivalLabel,
                  eggsToday: kienyejiEggsToday,
                  spots: kienyejiSpots,
                  labels: kienyejiLabels,
                  onEggs: () => _openSheet(const RecordEggsSheet()),
                  onMortality: () => _openSheet(const RecordMortalitySheet()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Broilers Tab ──────────────────────────────────────────────────────────

// Standard Cobb/Ross broiler growth targets by week
const _broilerTargets = {1: 180, 2: 420, 3: 780, 4: 1150, 5: 1580, 6: 1950};

class _BroilersTab extends StatelessWidget {
  final int birds, batches, mortality;
  final bool hasFlocks;
  final String avgWeight;
  final List<WeightRecordModel> recordedWeights;
  final List<FlSpot> spots;
  final List<String> labels;
  final VoidCallback onWeight, onMortality;

  const _BroilersTab({
    required this.birds, required this.batches, required this.mortality,
    required this.hasFlocks, required this.avgWeight,
    required this.recordedWeights,
    required this.spots, required this.labels,
    required this.onWeight, required this.onMortality,
  });

  @override
  Widget build(BuildContext context) {
    // Build map of week → recorded avg weight for quick lookup
    final recordedByWeek = {for (final w in recordedWeights) w.week: w.avgWeightGrams};

    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(14), context.hPad, context.bottomPad),
      children: [
        Row(children: [
          Expanded(child: _StatBox(label: 'Total Birds', value: _nf.format(birds), color: AppColors.primary)),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(label: 'Active Batches', value: '$batches')),
        ]),
        SizedBox(height: context.r(10)),
        Row(children: [
          Expanded(child: _StatBox(label: 'Avg Weight', value: avgWeight, color: avgWeight == '—' ? null : AppColors.primary)),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(label: 'Deaths Today', value: '$mortality', color: mortality > 0 ? AppColors.red : null)),
        ]),
        SizedBox(height: context.r(16)),
        _ChartCard(
          title: 'Weight Progress (g)',
          desc: 'Average body weight by week',
          spots: spots, color: AppColors.primary, labels: labels,
        ),
        SizedBox(height: context.r(16)),
        _WeeklyGrowthTable(recordedByWeek: recordedByWeek),
        SizedBox(height: context.r(16)),
        if (hasFlocks)
          _ActionRow(actions: [
            _Action(icon: Icons.monitor_weight_rounded, label: 'Record Weight', onTap: onWeight),
            _Action(icon: Icons.warning_amber_rounded, label: 'Log Mortality', onTap: onMortality, color: AppColors.red),
          ])
        else
          _NoBatchBanner(label: 'No broiler batches added yet'),
      ],
    );
  }
}

// ─── Layers Tab ────────────────────────────────────────────────────────────

class _LayersTab extends StatelessWidget {
  final int birds, batches, eggsToday, eggsYesterday;
  final bool hasFlocks;
  final List<FlSpot> spots;
  final List<String> labels;
  final VoidCallback onEggs, onMortality;

  const _LayersTab({
    required this.birds, required this.batches,
    required this.eggsToday, required this.eggsYesterday,
    required this.hasFlocks,
    required this.spots, required this.labels,
    required this.onEggs, required this.onMortality,
  });

  @override
  Widget build(BuildContext context) {
    final henDayPct = birds > 0 ? (eggsToday * 100 / birds) : 0.0;
    final vsYesterday = eggsYesterday > 0
        ? ((eggsToday - eggsYesterday) / eggsYesterday * 100).round()
        : null;
    final vsSub = vsYesterday == null
        ? 'no data yesterday'
        : vsYesterday >= 0
            ? '+$vsYesterday% vs yesterday'
            : '$vsYesterday% vs yesterday';

    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(14), context.hPad, context.bottomPad),
      children: [
        Row(children: [
          Expanded(child: _StatBox(label: 'Layer Birds', value: _nf.format(birds), color: AppColors.amber)),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(label: 'Active Batches', value: '$batches')),
        ]),
        SizedBox(height: context.r(10)),
        Row(children: [
          Expanded(child: _StatBox(
            label: "Today's Eggs",
            value: '$eggsToday',
            sub: vsSub,
            color: AppColors.amber,
          )),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(
            label: 'Production %',
            value: '${henDayPct.toStringAsFixed(1)}%',
            sub: 'Target: 85%',
            color: henDayPct >= 85 ? AppColors.primary : null,
          )),
        ]),
        SizedBox(height: context.r(16)),
        _ChartCard(
          title: 'Egg Production (7 days)',
          desc: 'Eggs collected per day',
          spots: spots, color: AppColors.amber, labels: labels,
        ),
        SizedBox(height: context.r(16)),
        if (hasFlocks)
          _ActionRow(actions: [
            _Action(icon: Icons.egg_outlined, label: 'Collect Eggs', onTap: onEggs, color: AppColors.amber),
            _Action(icon: Icons.warning_amber_rounded, label: 'Log Mortality', onTap: onMortality, color: AppColors.red),
          ])
        else
          _NoBatchBanner(label: 'No layer batches added yet'),
      ],
    );
  }
}

// ─── Kienyeji Tab ──────────────────────────────────────────────────────────

class _KienyejiTab extends StatelessWidget {
  final int birds, batches, eggsToday;
  final bool hasFlocks;
  final String survivalRate;
  final List<FlSpot> spots;
  final List<String> labels;
  final VoidCallback onEggs, onMortality;

  const _KienyejiTab({
    required this.birds, required this.batches,
    required this.hasFlocks,
    required this.survivalRate, required this.eggsToday,
    required this.spots, required this.labels,
    required this.onEggs, required this.onMortality,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(14), context.hPad, context.bottomPad),
      children: [
        Row(children: [
          Expanded(child: _StatBox(label: 'Kienyeji Birds', value: _nf.format(birds), color: AppColors.blue)),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(label: 'Active Batches', value: '$batches')),
        ]),
        SizedBox(height: context.r(10)),
        Row(children: [
          Expanded(child: _StatBox(label: 'Survival Rate', value: survivalRate, color: AppColors.blue)),
          SizedBox(width: context.r(10)),
          Expanded(child: _StatBox(label: 'Eggs Today', value: '$eggsToday')),
        ]),
        SizedBox(height: context.r(16)),
        _ChartCard(
          title: 'Flock Survival %',
          desc: 'Monthly flock survival rate',
          spots: spots, color: AppColors.blue, labels: labels,
        ),
        SizedBox(height: context.r(16)),
        if (hasFlocks)
          _ActionRow(actions: [
            _Action(icon: Icons.egg_outlined, label: 'Collect Eggs', onTap: onEggs, color: AppColors.blue),
            _Action(icon: Icons.warning_amber_rounded, label: 'Log Mortality', onTap: onMortality, color: AppColors.red),
          ])
        else
          _NoBatchBanner(label: 'No kienyeji batches added yet'),
      ],
    );
  }
}

// ─── Shared Widgets ────────────────────────────────────────────────────────

class _StatBox extends StatelessWidget {
  final String label, value;
  final String? sub;
  final Color? color;

  const _StatBox({required this.label, required this.value, this.sub, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.r(14)),
      decoration: BoxDecoration(
        color: color != null ? color!.withOpacity(0.08) : AppColors.n100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color != null ? color!.withOpacity(0.2) : AppColors.n200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: context.sp(10), color: AppColors.n500, fontWeight: FontWeight.w500)),
          SizedBox(height: context.r(4)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(fontSize: context.sp(20), fontWeight: FontWeight.w800, color: color ?? AppColors.n900)),
          ),
          if (sub != null) ...[
            SizedBox(height: context.r(2)),
            Text(sub!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: context.sp(9), color: AppColors.n500, height: 1.2)),
          ],
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title, desc;
  final List<FlSpot> spots;
  final Color color;
  final List<String> labels;

  const _ChartCard({
    required this.title, required this.desc,
    required this.spots, required this.color, required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.n100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.r(14), context.r(12), context.r(14), context.r(4)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w700, color: AppColors.n900)),
                Text(desc, style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
              ],
            ),
          ),
          spots.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(context.r(24)),
                  child: Center(child: Text('No data yet',
                      style: TextStyle(color: AppColors.n400, fontSize: context.sp(13)))),
                )
              : KkLineChart(spots: spots, color: color, labels: labels, height: context.r(110)),
        ],
      ),
    );
  }
}

class _Action {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _Action({required this.icon, required this.label, required this.onTap, this.color});
}

class _NoBatchBanner extends StatelessWidget {
  final String label;
  const _NoBatchBanner({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: context.r(18), horizontal: context.r(16)),
      decoration: BoxDecoration(
        color: AppColors.n100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.n200),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.n400, size: context.r(24)),
          SizedBox(height: context.r(6)),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: context.sp(12), color: AppColors.n500, fontWeight: FontWeight.w500)),
          SizedBox(height: context.r(2)),
          Text('Go to Flocks to add a batch first.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final List<_Action> actions;
  const _ActionRow({required this.actions});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: actions.map((a) {
        final col = a.color ?? AppColors.primary;
        return Expanded(
          child: GestureDetector(
            onTap: a.onTap,
            child: Container(
              margin: EdgeInsets.only(right: a == actions.last ? 0 : context.r(10)),
              padding: EdgeInsets.symmetric(vertical: context.r(14)),
              decoration: BoxDecoration(
                color: col.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: col.withOpacity(0.25)),
              ),
              child: Column(
                children: [
                  Icon(a.icon, color: col, size: context.r(22)),
                  SizedBox(height: context.r(6)),
                  Text(a.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w600, color: col)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─── Weekly Growth Table ───────────────────────────────────────────────────

class _WeeklyGrowthTable extends StatelessWidget {
  final Map<int, double> recordedByWeek;
  const _WeeklyGrowthTable({required this.recordedByWeek});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.n100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.r(14), context.r(12), context.r(14), context.r(8)),
            child: Text('Weekly Growth Table',
                style: TextStyle(
                    fontSize: context.sp(13), fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          ..._broilerTargets.entries.map((entry) {
            final week = entry.key;
            final target = entry.value;
            final actual = recordedByWeek[week];
            final isLast = week == _broilerTargets.keys.last;

            Color actualColor = AppColors.n400;
            if (actual != null) {
              actualColor = actual >= target * 0.95
                  ? AppColors.primary
                  : actual >= target * 0.85
                      ? AppColors.amber
                      : AppColors.red;
            }

            return Container(
              padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(10)),
              decoration: BoxDecoration(
                border: isLast
                    ? null
                    : const Border(bottom: BorderSide(color: AppColors.n100)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: context.r(28),
                    child: Text('W$week',
                        style: TextStyle(
                            fontSize: context.sp(12),
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary)),
                  ),
                  SizedBox(width: context.r(8)),
                  Expanded(
                    child: Text('Target',
                        style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${target}g',
                          style: TextStyle(
                              fontSize: context.sp(13),
                              fontWeight: FontWeight.w800,
                              color: AppColors.n900)),
                      if (actual != null) ...[
                        SizedBox(height: context.r(1)),
                        Text('${actual.toStringAsFixed(0)}g avg',
                            style: TextStyle(
                                fontSize: context.sp(10),
                                fontWeight: FontWeight.w600,
                                color: actualColor)),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
