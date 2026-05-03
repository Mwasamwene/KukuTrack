import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../providers/health_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/sale_provider.dart';
import 'kk_sheet.dart';
import 'alert_banner.dart';

class NotifButton extends ConsumerWidget {
  const NotifButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdueHealth = ref.watch(healthProvider).where((e) => e.isOverdue).length;
    final lowStock = ref.watch(inventoryProvider.notifier).lowStock.length;
    final overdueCredit = ref.watch(saleProvider).where((s) => s.isCredit && !s.isPaid).length;
    final hasNotifs = overdueHealth + lowStock + overdueCredit > 0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined, size: 22, color: AppColors.n700),
          onPressed: () => _show(context),
        ),
        if (hasNotifs)
          Positioned(
            right: 8, top: 8,
            child: Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: AppColors.red,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }

  void _show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => const _NotifSheet(),
    );
  }
}

class _NotifSheet extends ConsumerWidget {
  const _NotifSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdueHealth = ref.watch(healthProvider).where((e) => e.isOverdue).toList();
    final lowStock = ref.watch(inventoryProvider.notifier).lowStock;
    final overdueCredit = ref.watch(saleProvider).where((s) => s.isCredit && !s.isPaid).toList();

    return KkSheet(
      title: 'Notifications',
      saveLabel: 'Done',
      onSave: () => Navigator.pop(context),
      child: Column(
        children: [
          if (overdueHealth.isEmpty && lowStock.isEmpty && overdueCredit.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No new notifications', style: TextStyle(color: AppColors.n400))),
            ),
          ...overdueHealth.map((e) => AlertBanner(
                icon: Icons.warning_amber_rounded,
                title: '${e.name} overdue',
                sub: e.flockName,
                tag: 'Urgent',
              )),
          ...lowStock.map((i) => AlertBanner.warning(
                icon: Icons.bolt_rounded,
                title: '${i.name} stock low',
                sub: '${i.quantity.toStringAsFixed(0)} ${i.unit} remaining',
                tag: i.daysRemaining >= 0 ? '~${i.daysRemaining} days left' : null,
              )),
          ...overdueCredit.map((s) => AlertBanner.warning(
                icon: Icons.payments_outlined,
                title: 'Credit payment overdue',
                sub: '${s.buyerName} · TZS ${s.balance.toStringAsFixed(0)}',
              )),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
