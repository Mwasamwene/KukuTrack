import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../providers/alert_provider.dart';
import 'kk_sheet.dart';
import 'alert_banner.dart';

class NotifButton extends ConsumerWidget {
  const NotifButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasNotifs = ref.watch(visibleAlertsProvider).isNotEmpty;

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

IconData alertIcon(String ruleType) {
  switch (ruleType) {
    case 'overdue_vaccine':
      return Icons.warning_amber_rounded;
    case 'low_stock':
      return Icons.bolt_rounded;
    case 'credit_due':
      return Icons.payments_outlined;
    case 'mortality_anomaly':
      return Icons.monitor_heart_outlined;
    case 'feed_depletion':
      return Icons.hourglass_bottom_rounded;
    case 'weight_deviation':
      return Icons.monitor_weight_outlined;
    default:
      return Icons.info_outline;
  }
}

class _NotifSheet extends ConsumerWidget {
  const _NotifSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(visibleAlertsProvider);

    return KkSheet(
      title: 'Notifications',
      saveLabel: 'Done',
      onSave: () => Navigator.pop(context),
      child: Column(
        children: [
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No new notifications', style: TextStyle(color: AppColors.n400))),
            ),
          ...alerts.map((a) {
            final banner = a.severity == 'critical'
                ? AlertBanner(
                    icon: alertIcon(a.ruleType),
                    title: a.title,
                    sub: a.body ?? '',
                    onTap: () => ref.read(alertProvider.notifier).markRead(a.id),
                  )
                : AlertBanner.warning(
                    icon: alertIcon(a.ruleType),
                    title: a.title,
                    sub: a.body ?? '',
                    onTap: () => ref.read(alertProvider.notifier).markRead(a.id),
                  );
            return banner;
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
