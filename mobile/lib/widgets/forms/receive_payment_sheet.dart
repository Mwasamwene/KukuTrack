import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/sale_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/sale_provider.dart';
import '../kk_sheet.dart';

final _nf = NumberFormat('#,##0');

class ReceivePaymentSheet extends ConsumerStatefulWidget {
  final SaleModel sale;
  const ReceivePaymentSheet({super.key, required this.sale});

  @override
  ConsumerState<ReceivePaymentSheet> createState() => _ReceivePaymentSheetState();
}

class _ReceivePaymentSheetState extends ConsumerState<ReceivePaymentSheet> {
  final _amountCtrl = TextEditingController();
  String _method = 'Cash';

  static const _methods = ['Cash', 'Mpesa', 'HaloPesa', 'Airtel Money'];

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _remaining {
    final paid = double.tryParse(_amountCtrl.text) ?? 0;
    return (widget.sale.balance - paid).clamp(0, double.infinity);
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text) ?? widget.sale.balance;
    if (amount <= 0) return;
    await ref.read(saleProvider.notifier).receivePayment(widget.sale.id, amount);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final daysOverdue = widget.sale.dueDate != null
        ? DateTime.now().difference(widget.sale.dueDate!).inDays
        : 0;

    return KkSheet(
      title: 'Receive Payment',
      saveLabel: 'Mark as Paid',
      onSave: _save,
      child: Column(
        children: [
          Container(
            margin: EdgeInsets.only(bottom: context.r(16)),
            padding: EdgeInsets.all(context.r(14)),
            decoration: BoxDecoration(
              color: AppColors.amberBg,
              border: Border.all(color: AppColors.amberBorder, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OUTSTANDING CREDIT',
                    style: TextStyle(
                        fontSize: context.sp(9),
                        color: AppColors.amber,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7)),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.r(5)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'TZS ${_nf.format(widget.sale.balance)}',
                      style: TextStyle(
                          fontSize: context.sp(22),
                          fontWeight: FontWeight.w800,
                          color: AppColors.amber,
                          letterSpacing: -0.5),
                    ),
                  ),
                ),
                Text(
                  '${widget.sale.buyerName} · ${widget.sale.productLabel} · ${_nf.format(widget.sale.quantity)} ${widget.sale.quantityUnit}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: context.sp(11), color: const Color(0xFF92400E)),
                ),
                if (daysOverdue > 0)
                  Padding(
                    padding: EdgeInsets.only(top: context.r(5)),
                    child: Text(
                      '⚠ $daysOverdue day${daysOverdue == 1 ? '' : 's'} overdue',
                      style: TextStyle(fontSize: context.sp(10), color: AppColors.red, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          KkField(
            label: 'Amount Received (TZS)',
            child: TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: _nf.format(widget.sale.balance)),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_amountCtrl.text.isNotEmpty && _remaining > 0)
            Padding(
              padding: EdgeInsets.only(bottom: context.r(14), top: context.r(-8)),
              child: Text(
                'Partial · TZS ${_nf.format(_remaining)} will remain outstanding',
                style: TextStyle(fontSize: context.sp(11), color: AppColors.amber, fontWeight: FontWeight.w500),
              ),
            ),
          KkField(
            label: 'Payment Method',
            child: DropdownButtonFormField<String>(
              value: _method,
              decoration: const InputDecoration(),
              items: _methods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setState(() => _method = v ?? _method),
            ),
          ),
          KkField(
            label: 'Notes (optional)',
            child: TextFormField(
              decoration: const InputDecoration(hintText: 'e.g. Partial payment received'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
