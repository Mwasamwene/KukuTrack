import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/sale_provider.dart';
import '../kk_sheet.dart';

final _nf = NumberFormat('#,##0');

class SalesReportSheet extends ConsumerWidget {
  const SalesReportSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(saleProvider);
    final now = DateTime.now();
    final monthLabel = DateFormat('MMMM yyyy').format(now);

    final totalRevenue = sales.fold(0.0, (sum, s) => sum + s.totalAmount);
    final totalCollected = sales.fold(0.0, (sum, s) => sum + s.amountPaid);
    final creditBalance = sales.fold(0.0, (sum, s) => sum + s.balance);
    final paidCount = sales.where((s) => s.isPaid).length;
    final creditCount = sales.where((s) => !s.isPaid).length;

    double sumType(String type) =>
        sales.where((s) => s.productType == type).fold(0.0, (sum, s) => sum + s.totalAmount);

    double sumQty(String type) =>
        sales.where((s) => s.productType == type).fold(0.0, (sum, s) => sum + s.quantity);

    final eggQty = sumQty('eggs');
    final chickenQty = sumQty('live_chicken');
    final meatQty = sumQty('meat');
    final manureQty = sumQty('manure');

    final rows = [
      _ReportRow('Total Revenue', 'TZS ${_nf.format(totalRevenue)}', '${sales.length} sales'),
      if (eggQty > 0)
        _ReportRow('Eggs sold', '${_nf.format(eggQty)} trays', 'TZS ${_nf.format(sumType('eggs'))}'),
      if (chickenQty > 0)
        _ReportRow('Live chicken', '${_nf.format(chickenQty)} birds', 'TZS ${_nf.format(sumType('live_chicken'))}'),
      if (meatQty > 0)
        _ReportRow('Meat', '${_nf.format(meatQty)} kg', 'TZS ${_nf.format(sumType('meat'))}'),
      if (manureQty > 0)
        _ReportRow('Manure', '${_nf.format(manureQty)} bags', 'TZS ${_nf.format(sumType('manure'))}'),
      _ReportRow('Credit balance', 'TZS ${_nf.format(creditBalance)}', '$creditCount outstanding'),
      _ReportRow('Cash collected', 'TZS ${_nf.format(totalCollected)}', '$paidCount paid'),
    ];

    return KkSheet(
      title: 'Sales Report',
      saveLabel: 'Close',
      onSave: () => Navigator.pop(context),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: context.r(14)),
            padding: EdgeInsets.all(context.r(16)),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(monthLabel.toUpperCase(),
                    style: TextStyle(
                        fontSize: context.sp(9),
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7)),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.r(5)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'TZS ${_nf.format(totalRevenue)}',
                      style: TextStyle(
                          fontSize: context.sp(26),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -1),
                    ),
                  ),
                ),
                Text('Total revenue · ${sales.length} sales',
                    style: TextStyle(fontSize: context.sp(11), color: Colors.white70)),
              ],
            ),
          ),
          ...rows.map((r) => Container(
                padding: EdgeInsets.symmetric(vertical: context.r(11)),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.n100))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.label,
                              style: TextStyle(
                                  fontSize: context.sp(12), fontWeight: FontWeight.w500, color: AppColors.n900)),
                          const SizedBox(height: 1),
                          Text(r.sub,
                              style: TextStyle(fontSize: context.sp(10), color: AppColors.n400)),
                        ],
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(r.value,
                          style: TextStyle(
                              fontSize: context.sp(13), fontWeight: FontWeight.w700, color: AppColors.n900)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ReportRow {
  final String label, value, sub;
  const _ReportRow(this.label, this.value, this.sub);
}
