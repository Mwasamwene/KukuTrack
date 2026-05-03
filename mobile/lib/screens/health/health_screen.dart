import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/flock_model.dart';
import '../../core/models/health_event_model.dart';
import '../../core/models/mortality_model.dart';
import '../../core/utils/responsive.dart';
import '../../core/models/disease_model.dart';
import '../../providers/disease_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/mortality_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/administer_vaccine_sheet.dart';
import '../../widgets/forms/record_disease_sheet.dart';
import '../../widgets/forms/record_mortality_sheet.dart';

final _dateFmt = DateFormat('d MMM yyyy');
final _shortFmt = DateFormat('d MMM');

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final flocks = ref.read(flockProvider);
      ref.read(healthProvider.notifier).syncWithFlocks(flocks);
    });
  }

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
    final allEvents = ref.watch(healthProvider);
    final flocks = ref.watch(flockProvider).where((f) => f.status == 'active').toList();
    final mortality = ref.watch(mortalityProvider);
    final diseases = ref.watch(diseaseProvider);
    final mortalityNotifier = ref.read(mortalityProvider.notifier);
    final diseaseNotifier = ref.read(diseaseProvider.notifier);
    final healthNotifier = ref.read(healthProvider.notifier);

    final overdueCount = allEvents.where((e) => e.isOverdue).length;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Health'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      floatingActionButton: _tab == 1
          ? FloatingActionButton(
              onPressed: () => _openSheet(const RecordDiseaseSheet()),
              backgroundColor: AppColors.amber,
              child: const Icon(Icons.add_rounded, color: Colors.white),
            )
          : _tab == 2
              ? FloatingActionButton(
                  onPressed: () => _openSheet(const RecordMortalitySheet()),
                  backgroundColor: AppColors.red,
                  child: const Icon(Icons.add_rounded, color: Colors.white),
                )
              : null,
      body: Column(
        children: [
          // Tab bar
          Container(
            color: AppColors.white,
            padding: EdgeInsets.fromLTRB(context.hPad, context.r(4), context.hPad, context.r(10)),
            child: Row(
              children: [
                _TabButton(
                  label: 'Vaccines',
                  badge: overdueCount > 0 ? '$overdueCount' : null,
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                SizedBox(width: context.r(6)),
                _TabButton(
                  label: 'Disease Log',
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
                SizedBox(width: context.r(6)),
                _TabButton(
                  label: 'Mortality',
                  selected: _tab == 2,
                  onTap: () => setState(() => _tab = 2),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.n100),

          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                // ── Tab 0: Vaccine Schedule ──────────────────────────────
                _ScheduleTab(
                  flocks: flocks,
                  overdueCount: overdueCount,
                  healthNotifier: healthNotifier,
                  onAdminister: (e) => _openSheet(AdministerVaccineSheet(event: e)),
                ),
                // ── Tab 1: Disease Log ───────────────────────────────────
                _DiseaseTab(
                  records: diseases,
                  todayCount: diseaseNotifier.todayCount,
                  last7dCount: diseaseNotifier.last7dCount,
                ),
                // ── Tab 2: Mortality Log ─────────────────────────────────
                _MortalityTab(
                  records: mortality,
                  todayCount: mortalityNotifier.todayCount,
                  last7dCount: mortalityNotifier.last7dCount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tab Button ────────────────────────────────────────────────────────────

class _TabButton extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({required this.label, this.badge, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: context.r(9)),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.n100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: context.sp(12),
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.white : AppColors.n500,
                ),
              ),
              if (badge != null) ...[
                SizedBox(width: context.r(5)),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: context.r(5), vertical: 1),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white.withOpacity(0.25) : AppColors.red,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: context.sp(9),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Schedule Tab ──────────────────────────────────────────────────────────

class _ScheduleTab extends StatelessWidget {
  final List<FlockModel> flocks;
  final int overdueCount;
  final HealthNotifier healthNotifier;
  final void Function(HealthEventModel) onAdminister;

  const _ScheduleTab({
    required this.flocks,
    required this.overdueCount,
    required this.healthNotifier,
    required this.onAdminister,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(12), context.hPad, context.bottomPad),
      children: [
        // Overdue alert banner
        if (overdueCount > 0)
          Container(
            margin: EdgeInsets.only(bottom: context.r(12)),
            padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(11)),
            decoration: BoxDecoration(
              color: AppColors.redBg,
              border: Border.all(color: AppColors.redBorder),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.red, size: context.r(18)),
                SizedBox(width: context.r(8)),
                Expanded(
                  child: Text(
                    '$overdueCount vaccine${overdueCount == 1 ? '' : 's'} overdue across ${flocks.length} batches',
                    style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.red),
                  ),
                ),
              ],
            ),
          ),

        if (flocks.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: context.r(40)),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.vaccines_rounded, size: context.r(40), color: AppColors.n300),
                  SizedBox(height: context.r(12)),
                  Text('No active batches', style: TextStyle(color: AppColors.n400, fontSize: context.sp(14))),
                ],
              ),
            ),
          )
        else
          ...flocks.map((flock) {
            final events = healthNotifier.eventsForFlock(flock.id);
            return _FlockVaccineCard(
              flock: flock,
              events: events,
              onAdminister: onAdminister,
            );
          }),
      ],
    );
  }
}

// ─── Flock Vaccine Card ────────────────────────────────────────────────────

class _FlockVaccineCard extends StatefulWidget {
  final FlockModel flock;
  final List<HealthEventModel> events;
  final void Function(HealthEventModel) onAdminister;

  const _FlockVaccineCard({required this.flock, required this.events, required this.onAdminister});

  @override
  State<_FlockVaccineCard> createState() => _FlockVaccineCardState();
}

class _FlockVaccineCardState extends State<_FlockVaccineCard> {
  bool _expanded = true;

  @override
  void initState() {
    super.initState();
    // Auto-expand if any vaccine is overdue for this flock
    _expanded = widget.events.any((e) => e.isOverdue);
  }

  @override
  Widget build(BuildContext context) {
    final events = widget.events;
    final done = events.where((e) => e.isCompleted).length;
    final overdue = events.where((e) => e.isOverdue).length;
    final total = events.length;
    final progress = total > 0 ? done / total : 0.0;

    final (emoji, birdColor) = switch (widget.flock.birdType) {
      'layer' => ('🥚', AppColors.amber),
      'kienyeji' || 'improved' => ('🐓', AppColors.blue),
      _ => ('🐔', AppColors.primary),
    };

    final ageDays = DateTime.now().difference(widget.flock.startDate).inDays;

    return Container(
      margin: EdgeInsets.only(bottom: context.r(12)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: overdue > 0 ? AppColors.redBorder : AppColors.n200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // Header — tappable to expand/collapse
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: EdgeInsets.all(context.r(13)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(emoji, style: TextStyle(fontSize: context.sp(20))),
                      SizedBox(width: context.r(8)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${widget.flock.batchNumber} · ${widget.flock.houseName}',
                              style: TextStyle(
                                  fontSize: context.sp(13),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.n900),
                            ),
                            Text(
                              '${widget.flock.farmName} · Day $ageDays · ${widget.flock.birdTypeLabel}',
                              style: TextStyle(fontSize: context.sp(10), color: AppColors.n500),
                            ),
                          ],
                        ),
                      ),
                      // Progress chip
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(3)),
                        decoration: BoxDecoration(
                          color: overdue > 0
                              ? AppColors.redBg
                              : done == total
                                  ? AppColors.primaryBg
                                  : AppColors.n100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$done/$total',
                          style: TextStyle(
                            fontSize: context.sp(11),
                            fontWeight: FontWeight.w800,
                            color: overdue > 0
                                ? AppColors.red
                                : done == total
                                    ? AppColors.primary
                                    : AppColors.n700,
                          ),
                        ),
                      ),
                      SizedBox(width: context.r(6)),
                      Icon(
                        _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                        color: AppColors.n400,
                        size: context.r(20),
                      ),
                    ],
                  ),
                  SizedBox(height: context.r(10)),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: AppColors.n100,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        overdue > 0 ? AppColors.amber : AppColors.primary,
                      ),
                    ),
                  ),
                  if (overdue > 0) ...[
                    SizedBox(height: context.r(5)),
                    Text(
                      '$overdue vaccine${overdue == 1 ? '' : 's'} overdue',
                      style: TextStyle(
                          fontSize: context.sp(10),
                          color: AppColors.red,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Vaccine list (expanded)
          if (_expanded) ...[
            Divider(height: 1, color: AppColors.n100),
            ...events.map((event) => _VaccineRow(
                  event: event,
                  onAdminister: () => widget.onAdminister(event),
                )),
          ],
        ],
      ),
    );
  }
}

// ─── Vaccine Row ───────────────────────────────────────────────────────────

class _VaccineRow extends StatelessWidget {
  final HealthEventModel event;
  final VoidCallback onAdminister;

  const _VaccineRow({required this.event, required this.onAdminister});

  @override
  Widget build(BuildContext context) {
    final isDone = event.isCompleted;
    final isOverdue = event.isOverdue;

    final (iconData, iconColor, rowBg) = isDone
        ? (Icons.check_circle_rounded, AppColors.primary, Colors.transparent)
        : isOverdue
            ? (Icons.warning_amber_rounded, AppColors.red, AppColors.redBg)
            : (Icons.radio_button_unchecked_rounded, AppColors.n300, Colors.transparent);

    String dateText;
    if (isDone && event.completedDate != null) {
      dateText = 'Done ${_shortFmt.format(event.completedDate!)}';
    } else if (isOverdue) {
      dateText = '${event.daysOverdue}d overdue';
    } else {
      final days = event.daysUntilDue;
      dateText = days == 0 ? 'Due today' : 'In $days days · ${_shortFmt.format(event.dueDate)}';
    }

    return Container(
      color: rowBg,
      padding: EdgeInsets.symmetric(horizontal: context.r(13), vertical: context.r(10)),
      child: Row(
        children: [
          Icon(iconData, color: iconColor, size: context.r(18)),
          SizedBox(width: context.r(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.name,
                  style: TextStyle(
                    fontSize: context.sp(12),
                    fontWeight: FontWeight.w600,
                    color: isDone ? AppColors.n400 : AppColors.n900,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  children: [
                    if (event.scheduledDay != null) ...[
                      Text(
                        'Day ${event.scheduledDay}',
                        style: TextStyle(fontSize: context.sp(10), color: AppColors.n400),
                      ),
                      Text(' · ', style: TextStyle(fontSize: context.sp(10), color: AppColors.n300)),
                    ],
                    if (event.dose != null)
                      Text(
                        event.dose!,
                        style: TextStyle(fontSize: context.sp(10), color: AppColors.n500),
                      ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  dateText,
                  style: TextStyle(
                    fontSize: context.sp(10),
                    fontWeight: FontWeight.w600,
                    color: isDone
                        ? AppColors.primary
                        : isOverdue
                            ? AppColors.red
                            : AppColors.n400,
                  ),
                ),
              ],
            ),
          ),
          if (!isDone) ...[
            SizedBox(width: context.r(8)),
            GestureDetector(
              onTap: onAdminister,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: context.r(10), vertical: context.r(5)),
                decoration: BoxDecoration(
                  color: isOverdue ? AppColors.red : AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Administer',
                  style: TextStyle(
                    fontSize: context.sp(10),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Disease Tab ───────────────────────────────────────────────────────────

class _DiseaseTab extends StatelessWidget {
  final List<DiseaseModel> records;
  final int todayCount;
  final int last7dCount;

  const _DiseaseTab({
    required this.records,
    required this.todayCount,
    required this.last7dCount,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(12), context.hPad, context.bottomPad),
      children: [
        Row(children: [
          Expanded(
            child: _SummaryBox(
              label: 'Cases Today',
              value: '$todayCount',
              color: todayCount > 0 ? AppColors.amber : AppColors.primary,
            ),
          ),
          SizedBox(width: context.r(10)),
          Expanded(
            child: _SummaryBox(
              label: 'Affected (7 days)',
              value: '$last7dCount',
              color: last7dCount > 0 ? AppColors.amber : AppColors.primary,
            ),
          ),
        ]),
        SizedBox(height: context.r(16)),
        Row(
          children: [
            Text('Disease Records',
                style: TextStyle(
                    fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
            const Spacer(),
            Text('${records.length} total',
                style: TextStyle(fontSize: context.sp(11), color: AppColors.n400)),
          ],
        ),
        SizedBox(height: context.r(8)),
        if (records.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: context.r(32)),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.health_and_safety_rounded, size: context.r(36), color: AppColors.primaryBg),
                  SizedBox(height: context.r(8)),
                  Text('No disease events recorded',
                      style: TextStyle(color: AppColors.n400, fontSize: context.sp(13))),
                ],
              ),
            ),
          )
        else
          ...records.map((d) => _DiseaseCard(record: d)),
      ],
    );
  }
}

class _DiseaseCard extends StatelessWidget {
  final DiseaseModel record;
  const _DiseaseCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final iconSize = context.r(34);
    return Container(
      margin: EdgeInsets.only(bottom: context.r(7)),
      padding: EdgeInsets.symmetric(horizontal: context.r(13), vertical: context.r(11)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.amberBorder),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text('🦠', style: TextStyle(fontSize: context.sp(16)))),
          ),
          SizedBox(width: context.r(11)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.diseaseName} · ${record.flockName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.n900),
                ),
                const SizedBox(height: 2),
                Text(
                  '${record.affectedCount} bird${record.affectedCount == 1 ? '' : 's'} affected',
                  style: TextStyle(fontSize: context.sp(10), color: AppColors.amber, fontWeight: FontWeight.w500),
                ),
                if (record.treatment != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    record.treatment!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: context.sp(10), color: AppColors.n500),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: context.r(8)),
          Text(_shortFmt.format(record.date),
              style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
        ],
      ),
    );
  }
}

// ─── Mortality Tab ─────────────────────────────────────────────────────────

class _MortalityTab extends StatelessWidget {
  final List<MortalityModel> records;
  final int todayCount;
  final int last7dCount;

  const _MortalityTab({
    required this.records,
    required this.todayCount,
    required this.last7dCount,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(context.hPad, context.r(12), context.hPad, context.bottomPad),
      children: [
        Row(children: [
          Expanded(
            child: _SummaryBox(
              label: 'Deaths Today',
              value: '$todayCount',
              color: todayCount > 0 ? AppColors.red : AppColors.primary,
            ),
          ),
          SizedBox(width: context.r(10)),
          Expanded(
            child: _SummaryBox(
              label: 'Deaths (7 days)',
              value: '$last7dCount',
              color: last7dCount > 0 ? AppColors.amber : AppColors.primary,
            ),
          ),
        ]),
        SizedBox(height: context.r(16)),
        Row(
          children: [
            Text('Recent Records',
                style: TextStyle(
                    fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.n900)),
            const Spacer(),
            Text('${records.length} total',
                style: TextStyle(fontSize: context.sp(11), color: AppColors.n400)),
          ],
        ),
        SizedBox(height: context.r(8)),
        if (records.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: context.r(32)),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.favorite_rounded, size: context.r(36), color: AppColors.primaryBg),
                  SizedBox(height: context.r(8)),
                  Text('No mortality recorded',
                      style: TextStyle(color: AppColors.n400, fontSize: context.sp(13))),
                ],
              ),
            ),
          )
        else
          ...records.map((m) => _MortalityCard(record: m)),
      ],
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label, value;
  final Color color;
  const _SummaryBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.r(14)),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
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
                style: TextStyle(fontSize: context.sp(22), fontWeight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }
}

class _MortalityCard extends StatelessWidget {
  final MortalityModel record;
  const _MortalityCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final iconSize = context.r(34);
    return Container(
      margin: EdgeInsets.only(bottom: context.r(7)),
      padding: EdgeInsets.symmetric(horizontal: context.r(13), vertical: context.r(11)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.n200),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Container(
            width: iconSize, height: iconSize,
            decoration: BoxDecoration(color: AppColors.redBg, borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text('💀', style: TextStyle(fontSize: context.sp(16)))),
          ),
          SizedBox(width: context.r(11)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.count} bird${record.count == 1 ? '' : 's'} · ${record.flockName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.n900),
                ),
                const SizedBox(height: 2),
                Text(record.cause, style: TextStyle(fontSize: context.sp(10), color: AppColors.n500)),
              ],
            ),
          ),
          Text(_shortFmt.format(record.date),
              style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
        ],
      ),
    );
  }
}
