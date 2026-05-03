import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/task_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/flock_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/task_template_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/add_task_sheet.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  DateTime _date = DateTime.now();
  String _filter = 'All Tasks';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync(_date));
  }

  Future<void> _sync(DateTime date) async {
    final notifier = ref.read(taskProvider.notifier);
    final flocks = ref.read(flockProvider);
    final templates = ref.read(taskTemplateProvider);
    await notifier.syncAgeBasedTasks(date, flocks, templates);
  }

  void _prevDay() {
    final d = _date.subtract(const Duration(days: 1));
    setState(() => _date = d);
    _sync(d);
  }

  void _nextDay() {
    final d = _date.add(const Duration(days: 1));
    setState(() => _date = d);
    _sync(d);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(taskProvider);
    final notifier = ref.read(taskProvider.notifier);
    final completed = notifier.completedCount;
    final total = notifier.totalCount;
    final progress = total > 0 ? completed / total : 0.0;

    bool visible(TaskModel t) => _filter == 'All Tasks' || t.badgeLabel == _filter;

    final morning = notifier.morning.where(visible).toList();
    final midday = notifier.midday.where(visible).toList();
    final evening = notifier.evening.where(visible).toList();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Daily Tasks'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          useSafeArea: true,
          builder: (_) => const AddTaskSheet(),
        ),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(context.hPad, context.r(6), context.hPad, context.bottomPad),
        children: [
          // Date navigation
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, color: AppColors.n500),
                onPressed: _prevDay,
              ),
              Expanded(
                child: Text(
                  DateFormat('EEEE, d MMM yyyy').format(_date),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w600, color: AppColors.n900),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: AppColors.n500),
                onPressed: _nextDay,
              ),
            ],
          ),

          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All Tasks', 'Broiler', 'Layer', 'Kienyeji'].map((f) {
                final sel = _filter == f;
                return GestureDetector(
                  onTap: () => setState(() => _filter = f),
                  child: Container(
                    margin: EdgeInsets.only(right: context.r(7)),
                    padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(6)),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : AppColors.n100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(f,
                        style: TextStyle(
                            fontSize: context.sp(12),
                            fontWeight: FontWeight.w600,
                            color: sel ? AppColors.white : AppColors.n500)),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: context.r(12)),

          // Progress
          Container(
            padding: EdgeInsets.all(context.r(14)),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border.all(color: AppColors.n200),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Today's Progress",
                        style: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w600, color: AppColors.n500)),
                    Text('$completed/$total completed',
                        style: TextStyle(fontSize: context.sp(11), color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ],
                ),
                SizedBox(height: context.r(7)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.n100,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.r(14)),

          _TaskSection(title: '🌅 Morning', tasks: morning),
          _TaskSection(title: '☀ Midday', tasks: midday),
          _TaskSection(title: '🌙 Evening', tasks: evening),

          if (tasks.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: context.r(32)),
              child: Center(
                child: Text('No tasks for this day',
                    style: TextStyle(color: AppColors.n400, fontSize: context.sp(14))),
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskSection extends ConsumerWidget {
  final String title;
  final List<TaskModel> tasks;

  const _TaskSection({required this.title, required this.tasks});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: context.r(8)),
          child: Text(title,
              style: TextStyle(
                  fontSize: context.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.n500,
                  letterSpacing: 0.6)),
        ),
        ...tasks.map((t) => _TaskItem(task: t)),
        SizedBox(height: context.r(12)),
      ],
    );
  }
}

class _TaskItem extends ConsumerWidget {
  final TaskModel task;
  const _TaskItem({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOverdue = task.isOverdue && !task.isDone;
    final badgeColor = switch (task.birdType) {
      'layer' => AppColors.amber,
      'kienyeji' || 'improved' => AppColors.blue,
      _ => AppColors.primary,
    };
    final checkSize = context.r(22);

    return GestureDetector(
      onTap: () => ref.read(taskProvider.notifier).toggle(task.id),
      child: Container(
        margin: EdgeInsets.only(bottom: context.r(7)),
        padding: EdgeInsets.symmetric(horizontal: context.r(12), vertical: context.r(11)),
        decoration: BoxDecoration(
          color: isOverdue ? AppColors.redBg : AppColors.white,
          border: Border.all(color: isOverdue ? AppColors.redBorder : AppColors.n200),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Opacity(
          opacity: task.isDone ? 0.55 : 1.0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: checkSize, height: checkSize,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: task.isDone ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: task.isDone ? AppColors.primary : AppColors.n300, width: 2),
                ),
                child: task.isDone
                    ? Icon(Icons.check_rounded, color: Colors.white, size: context.r(13))
                    : null,
              ),
              SizedBox(width: context.r(11)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.n900,
                        decoration: task.isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    SizedBox(height: context.r(3)),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: context.r(6), vertical: context.r(2)),
                          decoration: BoxDecoration(
                            color: badgeColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(task.badgeLabel,
                              style: TextStyle(fontSize: context.sp(9), fontWeight: FontWeight.w600, color: badgeColor)),
                        ),
                        SizedBox(width: context.r(5)),
                        Text('🕐 ${task.time}',
                            style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
                      ],
                    ),
                  ],
                ),
              ),
              if (isOverdue)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: context.r(6), vertical: context.r(2)),
                  decoration: BoxDecoration(color: AppColors.redBg, borderRadius: BorderRadius.circular(5)),
                  child: Text('Overdue',
                      style: TextStyle(fontSize: context.sp(9), fontWeight: FontWeight.w700, color: AppColors.red)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
