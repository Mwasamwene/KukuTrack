import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/poultry_constants.dart';
import '../../core/models/sale_model.dart';
import '../../core/utils/responsive.dart';
import '../../providers/egg_provider.dart';
import '../../providers/farm_provider.dart';
import '../../providers/flock_provider.dart';
import '../../providers/lookups_provider.dart';
import '../../providers/sale_provider.dart';
import '../kk_sheet.dart';

class RecordSaleSheet extends ConsumerStatefulWidget {
  const RecordSaleSheet({super.key});

  @override
  ConsumerState<RecordSaleSheet> createState() => _RecordSaleSheetState();
}

class _RecordSaleSheetState extends ConsumerState<RecordSaleSheet> {
  final _formKey = GlobalKey<FormState>();

  String _product = 'Eggs';
  String? _farmId;
  final _qtyCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _buyerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _isCredit = false;
  String _payMethod = 'Cash';
  final _amountCtrl = TextEditingController();
  DateTime? _dueDate;
  final _notesCtrl = TextEditingController();

  String get _qtyLabel {
    switch (_product) {
      case 'Eggs': return 'Trays';
      case 'Live chicken': return 'Birds';
      case 'Meat': return 'Weight (kg)';
      case 'Manure': return 'Bags';
      default: return 'Quantity';
    }
  }

  String get _priceLabel {
    switch (_product) {
      case 'Eggs': return 'Price / tray (TZS)';
      case 'Live chicken': return 'Price / bird (TZS)';
      case 'Meat': return 'Price / kg (TZS)';
      case 'Manure': return 'Price / bag (TZS)';
      default: return 'Price (TZS)';
    }
  }

  String get _qtyUnit {
    switch (_product) {
      case 'Eggs': return 'trays';
      case 'Live chicken': return 'birds';
      case 'Meat': return 'kg';
      case 'Manure': return 'bags';
      default: return 'units';
    }
  }

  String get _productType {
    switch (_product) {
      case 'Live chicken': return 'live_chicken';
      default: return _product.toLowerCase();
    }
  }

  /// Raw eggs collected minus raw eggs already sold (trays × [eggsPerTray]).
  int get _availableEggs {
    final collected = ref.watch(eggProvider).fold<int>(0, (sum, e) => sum + e.goodEggs);
    final sold = ref
        .watch(saleProvider)
        .where((s) => s.productType == 'eggs')
        .fold<double>(0, (sum, s) => sum + s.quantity * eggsPerTray);
    return (collected - sold).clamp(0, double.infinity).floor();
  }

  int get _availableBirds => ref
      .watch(flockProvider)
      .where((f) => f.status == 'active')
      .fold<int>(0, (sum, f) => sum + f.currentCount);

  double get _total {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    final price = double.tryParse(_priceCtrl.text) ?? 0;
    return qty * price;
  }

  double get _remaining {
    final paid = double.tryParse(_amountCtrl.text) ?? 0;
    return (_total - paid).clamp(0, double.infinity);
  }

  void _updateAmount() {
    if (!_isCredit && _total > 0) {
      _amountCtrl.text = _total.toStringAsFixed(0);
    }
  }

  Future<void> _pickDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_farmId == null) return;

    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    final price = double.tryParse(_priceCtrl.text) ?? 0;
    final total = qty * price;
    final paid = _isCredit ? (double.tryParse(_amountCtrl.text) ?? 0) : total;

    final sale = SaleModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      farmId: _farmId!,
      productType: _productType,
      quantity: qty,
      quantityUnit: _qtyUnit,
      pricePerUnit: price,
      totalAmount: total,
      buyerName: _buyerCtrl.text.trim(),
      buyerPhone: _isCredit ? _phoneCtrl.text.trim() : null,
      isCredit: _isCredit,
      paymentMethod: _isCredit ? 'Credit' : _payMethod,
      amountPaid: paid,
      saleDate: DateTime.now(),
      dueDate: _isCredit ? _dueDate : null,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await ref.read(saleProvider.notifier).add(sale);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _buyerCtrl.dispose();
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(lookupsProvider)['saleProducts'] ?? const ['Eggs', 'Live chicken', 'Meat', 'Manure'];
    final payMethods = ref.watch(lookupsProvider)['paymentMethods'] ?? const ['Cash', 'Mpesa', 'HaloPesa', 'Airtel Money'];
    if (!products.contains(_product)) _product = products.first;
    if (!payMethods.contains(_payMethod)) _payMethod = payMethods.first;
    final farms = ref.watch(farmProvider);
    if (_farmId == null && farms.isNotEmpty) _farmId = farms.first.id;

    return KkSheet(
      title: 'Record Sale',
      saveLabel: 'Save Sale',
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KkField(
              label: 'Farm',
              child: DropdownButtonFormField<String>(
                value: _farmId,
                decoration: const InputDecoration(),
                items: farms.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))).toList(),
                onChanged: (v) => setState(() => _farmId = v),
              ),
            ),
            KkField(
              label: 'Product',
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 3,
                children: products.map((p) {
                  final sel = _product == p;
                  return GestureDetector(
                    onTap: () => setState(() => _product = p),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primaryBg : AppColors.white,
                        border: Border.all(
                          color: sel ? AppColors.primary : AppColors.n200,
                          width: sel ? 2 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                          color: sel ? AppColors.primary : AppColors.n700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_product == 'Eggs' && _availableEggs < eggsPerTray)
              Container(
                padding: EdgeInsets.all(context.r(14)),
                margin: EdgeInsets.only(bottom: context.r(12)),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  border: Border.all(color: AppColors.amberBorder),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _availableEggs == 0
                      ? 'No eggs collected yet. Record an egg collection first.'
                      : 'Only $_availableEggs eggs collected — not enough for a full tray.',
                  style: TextStyle(fontSize: context.sp(12), color: AppColors.amber),
                ),
              ),
            if ((_product == 'Live chicken' || _product == 'Meat') && _availableBirds <= 0)
              Container(
                padding: EdgeInsets.all(context.r(14)),
                margin: EdgeInsets.only(bottom: context.r(12)),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  border: Border.all(color: AppColors.amberBorder),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  'No birds available. Add an active batch first.',
                  style: TextStyle(fontSize: context.sp(12), color: AppColors.amber),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: KkField(
                    label: _qtyLabel,
                    child: TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: '0'),
                      onChanged: (_) { setState(() {}); _updateAmount(); },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        final val = double.tryParse(v) ?? 0;
                        if (val <= 0) return 'Must be > 0';
                        if (_product == 'Eggs') {
                          final availableTrays = _availableEggs / eggsPerTray;
                          if (availableTrays < 1) return 'No eggs available to sell';
                          if (val > availableTrays) return 'Only ${availableTrays.floor()} trays available';
                        } else if (_product == 'Live chicken') {
                          if (_availableBirds <= 0) return 'No birds available to sell';
                          if (val > _availableBirds) return 'Only $_availableBirds birds available';
                        } else if (_product == 'Meat' && _availableBirds <= 0) {
                          return 'No birds available to sell';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KkField(
                    label: _priceLabel,
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: '0'),
                      onChanged: (_) { setState(() {}); _updateAmount(); },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if ((double.tryParse(v) ?? 0) <= 0) return 'Must be > 0';
                        return null;
                      },
                    ),
                  ),
                ),
              ],
            ),
            if (_total > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'Total: TZS ${_total.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
              ),
            KkField(
              label: 'Buyer (optional)',
              child: TextFormField(
                controller: _buyerCtrl,
                decoration: const InputDecoration(hintText: 'e.g. Mama Jane'),
              ),
            ),
            // Credit toggle
            GestureDetector(
              onTap: () { setState(() => _isCredit = !_isCredit); _updateAmount(); },
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: _isCredit ? AppColors.amberBg : AppColors.n100,
                  border: Border.all(color: _isCredit ? AppColors.amberBorder : AppColors.n200, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sell on credit',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _isCredit ? AppColors.amber : AppColors.n700),
                          ),
                          const SizedBox(height: 1),
                          const Text('Skip payment, track balance', style: TextStyle(fontSize: 10, color: AppColors.n500)),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 38, height: 22,
                      decoration: BoxDecoration(
                        color: _isCredit ? AppColors.amber : AppColors.n300,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: AnimatedAlign(
                        duration: const Duration(milliseconds: 180),
                        alignment: _isCredit ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.all(3),
                          width: 16, height: 16,
                          decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isCredit) ...[
              KkField(
                label: 'Phone Number',
                child: TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: 'e.g. 0712 345 678'),
                  validator: (v) {
                    if (_isCredit && (v == null || v.trim().isEmpty)) return 'Phone is required for credit sales';
                    return null;
                  },
                ),
              ),
              if (_remaining > 0 && _amountCtrl.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Partial · TZS ${_remaining.toStringAsFixed(0)} remaining',
                    style: const TextStyle(fontSize: 11, color: AppColors.amber, fontWeight: FontWeight.w500),
                  ),
                ),
              KkField(
                label: 'Due Date (optional)',
                child: GestureDetector(
                  onTap: _pickDue,
                  child: InputDecorator(
                    decoration: const InputDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dueDate != null
                                ? '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}'
                                : 'Select date...',
                            style: TextStyle(fontSize: 13, color: _dueDate != null ? AppColors.n900 : AppColors.n400),
                          ),
                        ),
                        const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.n400),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (!_isCredit) ...[
              KkField(
                label: 'Payment Method',
                child: DropdownButtonFormField<String>(
                  value: _payMethod,
                  decoration: const InputDecoration(),
                  items: payMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setState(() => _payMethod = v ?? _payMethod),
                ),
              ),
              KkField(
                label: 'Amount (TZS)',
                child: TextFormField(
                  controller: _amountCtrl,
                  readOnly: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: _total > 0 ? _total.toStringAsFixed(0) : '0',
                    suffixIcon: const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.n400),
                  ),
                  style: const TextStyle(color: AppColors.n700),
                ),
              ),
            ],
            KkField(
              label: 'Notes (optional)',
              child: TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(hintText: 'Any notes...'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
