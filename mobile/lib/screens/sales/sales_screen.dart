import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/sale_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/sale_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/record_sale_sheet.dart';
import '../../widgets/forms/receive_payment_sheet.dart';
import '../../widgets/forms/sales_report_sheet.dart';

final _nf = NumberFormat('#,##0');
final _dateFmt = DateFormat('d MMM yyyy');

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  String _tab = 'All';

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
    final sales = ref.watch(saleProvider);
    final notifier = ref.read(saleProvider.notifier);

    final totalRevenue = notifier.totalRevenue;
    final creditBalance = notifier.creditBalance;
    final creditCount = notifier.creditSales.length;

    final filtered = _tab == 'Credit'
        ? sales.where((s) => s.isCredit && !s.isPaid).toList()
        : sales;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Sales'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded, color: AppColors.primary),
            onPressed: () => _openSheet(const SalesReportSheet()),
          ),
          const NotifButton(),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openSheet(const RecordSaleSheet()),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(context.hPad, context.r(10), context.hPad, context.bottomPad),
        children: [
          // Stat cards
          Row(children: [
            Expanded(child: _StatCard(
              label: 'Total Revenue',
              value: 'TZS ${_nf.format(totalRevenue)}',
              icon: Icons.payments_rounded,
              color: AppColors.primary,
            )),
            SizedBox(width: context.r(10)),
            Expanded(child: _StatCard(
              label: 'Credit Balance',
              value: 'TZS ${_nf.format(creditBalance)}',
              icon: Icons.account_balance_wallet_rounded,
              color: creditBalance > 0 ? AppColors.amber : AppColors.n500,
              sub: '$creditCount outstanding',
            )),
          ]),
          SizedBox(height: context.r(14)),

          // Tab filter
          Row(
            children: ['All', 'Credit'].map((t) {
              final sel = _tab == t;
              return GestureDetector(
                onTap: () => setState(() => _tab = t),
                child: Container(
                  margin: EdgeInsets.only(right: context.r(8)),
                  padding: EdgeInsets.symmetric(horizontal: context.r(16), vertical: context.r(7)),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primary : AppColors.n100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(t,
                      style: TextStyle(
                          fontSize: context.sp(12),
                          fontWeight: FontWeight.w600,
                          color: sel ? AppColors.white : AppColors.n500)),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: context.r(12)),

          // Sale list
          if (filtered.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: context.r(32)),
              child: Center(
                child: Text(
                  _tab == 'Credit' ? 'No outstanding credit' : 'No sales recorded',
                  style: TextStyle(color: AppColors.n400, fontSize: context.sp(14)),
                ),
              ),
            )
          else
            ...filtered.map((s) => _SaleCard(
                  sale: s,
                  onCollect: () => _openSheet(ReceivePaymentSheet(sale: s)),
                )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final String? sub;

  const _StatCard({
    required this.label, required this.value,
    required this.icon, required this.color, this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.r(14)),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: context.r(15), color: color),
            SizedBox(width: context.r(5)),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: context.sp(10), color: color, fontWeight: FontWeight.w600)),
            ),
          ]),
          SizedBox(height: context.r(6)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w800, color: color)),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: TextStyle(fontSize: context.sp(10), color: AppColors.n500)),
          ],
        ],
      ),
    );
  }
}

class _SaleCard extends StatelessWidget {
  final SaleModel sale;
  final VoidCallback onCollect;

  const _SaleCard({required this.sale, required this.onCollect});

  @override
  Widget build(BuildContext context) {
    final isCredit = sale.isCredit && !sale.isPaid;
    final statusColor = isCredit ? AppColors.amber : AppColors.primary;
    final statusLabel = isCredit ? 'Credit' : 'Paid';

    return Container(
      margin: EdgeInsets.only(bottom: context.r(8)),
      padding: EdgeInsets.all(context.r(13)),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: isCredit ? AppColors.amberBorder : AppColors.n200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sale.buyerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w700, color: AppColors.n900)),
                    const SizedBox(height: 2),
                    Text('${sale.productLabel} · ${_nf.format(sale.quantity)} ${sale.quantityUnit}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: context.sp(11), color: AppColors.n500)),
                  ],
                ),
              ),
              SizedBox(width: context.r(8)),
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(3)),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(statusLabel,
                    style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: statusColor)),
              ),
            ],
          ),
          SizedBox(height: context.r(10)),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('TZS ${_nf.format(sale.totalAmount)}',
                      style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w800, color: AppColors.n900)),
                ),
              ),
              Text(_dateFmt.format(sale.saleDate),
                  style: TextStyle(fontSize: context.sp(11), color: AppColors.n400)),
            ],
          ),
          if (isCredit) ...[
            SizedBox(height: context.r(8)),
            const Divider(height: 1, color: AppColors.n100),
            SizedBox(height: context.r(8)),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Balance: TZS ${_nf.format(sale.balance)}',
                          style: TextStyle(fontSize: context.sp(11), color: AppColors.amber, fontWeight: FontWeight.w600)),
                      if (sale.buyerPhone != null && sale.buyerPhone!.isNotEmpty)
                        Text('📞 ${sale.buyerPhone!}',
                            style: TextStyle(fontSize: context.sp(10), color: AppColors.n500)),
                      if (sale.dueDate != null)
                        Text(
                          'Due: ${_dateFmt.format(sale.dueDate!)}',
                          style: TextStyle(
                            fontSize: context.sp(10),
                            color: sale.dueDate!.isBefore(DateTime.now()) ? AppColors.red : AppColors.n400,
                          ),
                        ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onCollect,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: context.r(12), vertical: context.r(6)),
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Collect',
                        style: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
