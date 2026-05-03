import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/health_event_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/health_provider.dart';
import '../../providers/lookups_provider.dart';
import '../kk_sheet.dart';

class AdministerVaccineSheet extends ConsumerStatefulWidget {
  final HealthEventModel event;
  const AdministerVaccineSheet({super.key, required this.event});

  @override
  ConsumerState<AdministerVaccineSheet> createState() => _AdministerVaccineSheetState();
}

class _AdministerVaccineSheetState extends ConsumerState<AdministerVaccineSheet> {
  DateTime _administeredDate = DateTime.now();
  String _method = 'Drinking water';
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _administeredDate,
      firstDate: widget.event.dueDate.subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _administeredDate = picked);
  }

  Future<void> _save() async {
    await ref.read(healthProvider.notifier).markComplete(
          widget.event.id,
          administeredDate: _administeredDate,
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final methods = ref.watch(lookupsProvider)['adminMethods'] ??
        const ['Drinking water', 'Eye drop', 'Wing-web stab', 'Intramuscular injection', 'Subcutaneous injection', 'Spray'];
    if (!methods.contains(_method)) _method = methods.first;

    final event = widget.event;
    final dateFmt = DateFormat('d MMM yyyy');
    final isOverdue = event.isOverdue;

    return KkSheet(
      title: 'Administer Vaccine',
      saveLabel: 'Mark as Administered',
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vaccine info card
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: context.r(16)),
            padding: EdgeInsets.all(context.r(14)),
            decoration: BoxDecoration(
              color: isOverdue ? AppColors.redBg : AppColors.primaryBg,
              border: Border.all(
                color: isOverdue ? AppColors.redBorder : AppColors.primary.withOpacity(0.25),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(3)),
                      decoration: BoxDecoration(
                        color: isOverdue ? AppColors.red : AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isOverdue ? '${event.daysOverdue}d OVERDUE' : 'DUE ${dateFmt.format(event.dueDate).toUpperCase()}',
                        style: TextStyle(
                          fontSize: context.sp(9),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.r(8)),
                Text(
                  event.name,
                  style: TextStyle(
                    fontSize: context.sp(16),
                    fontWeight: FontWeight.w700,
                    color: AppColors.n900,
                  ),
                ),
                if (event.dose != null) ...[
                  SizedBox(height: context.r(2)),
                  Text(
                    event.dose!,
                    style: TextStyle(fontSize: context.sp(12), color: AppColors.n500),
                  ),
                ],
                SizedBox(height: context.r(8)),
                Row(
                  children: [
                    Icon(Icons.home_work_rounded, size: context.r(13), color: AppColors.n400),
                    SizedBox(width: context.r(4)),
                    Text(
                      event.flockName,
                      style: TextStyle(fontSize: context.sp(11), color: AppColors.n500, fontWeight: FontWeight.w500),
                    ),
                    if (event.scheduledDay != null) ...[
                      SizedBox(width: context.r(8)),
                      Text('·', style: TextStyle(color: AppColors.n400, fontSize: context.sp(11))),
                      SizedBox(width: context.r(8)),
                      Icon(Icons.calendar_today_rounded, size: context.r(13), color: AppColors.n400),
                      SizedBox(width: context.r(4)),
                      Text(
                        'Day ${event.scheduledDay}',
                        style: TextStyle(fontSize: context.sp(11), color: AppColors.n500),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Date administered
          KkField(
            label: 'Date Administered',
            child: GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(13)),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.n200),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: context.r(16), color: AppColors.primary),
                    SizedBox(width: context.r(10)),
                    Text(
                      DateFormat('EEEE, d MMM yyyy').format(_administeredDate),
                      style: TextStyle(fontSize: context.sp(13), color: AppColors.n900),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Administration method
          KkField(
            label: 'Administration Method',
            child: DropdownButtonFormField<String>(
              value: _method,
              decoration: const InputDecoration(),
              isExpanded: true,
              items: methods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _method = v ?? _method),
            ),
          ),

          // Notes
          KkField(
            label: 'Notes (optional)',
            child: TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'e.g. Dose diluted in 20L, birds responded well',
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
