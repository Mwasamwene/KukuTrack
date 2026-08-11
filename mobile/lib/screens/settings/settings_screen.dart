import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_provider.dart';
import '../../widgets/notif_button.dart';
import '../../widgets/forms/lookup_manager_sheet.dart';
import '../../widgets/forms/task_templates_sheet.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final auth = ref.watch(authProvider);
    final sync = ref.watch(syncProvider);
    final syncValue = sync.isSyncing
        ? 'Syncing…'
        : sync.lastSyncAt != null
            ? 'Synced ${DateFormat('h:mm a').format(sync.lastSyncAt!)}'
            : 'Tap to sync';
    final roleLabel = switch (auth.userRole?.toLowerCase()) {
      'manager' => 'Manager',
      'staff' => 'Staff',
      _ => 'Farm Admin',
    };

    void openLookup(String key, String title) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (_) => LookupManagerSheet(lookupKey: key, title: title),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Settings'),
        actions: const [NotifButton(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(context.hPad, context.r(10), context.hPad, context.bottomPad),
        children: [
          // Profile card
          Container(
            padding: EdgeInsets.all(context.r(16)),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: context.r(52), height: context.r(52),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: Text('👨‍🌾', style: TextStyle(fontSize: context.sp(24)))),
                ),
                SizedBox(width: context.r(14)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(auth.userName ?? 'Farm User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w700, color: Colors.white)),
                      SizedBox(height: context.r(2)),
                      Text(auth.userEmail ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: context.sp(11), color: Colors.white70)),
                      SizedBox(height: context.r(6)),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: context.r(8), vertical: context.r(3)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(roleLabel,
                            style: TextStyle(fontSize: context.sp(10), fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_rounded, color: Colors.white70, size: context.r(18)),
              ],
            ),
          ),
          SizedBox(height: context.r(20)),

          // Manage Lists section
          _SectionTitle('Manage Lists', context),
          SizedBox(height: context.r(8)),
          _InfoRow(
            icon: Icons.task_alt_rounded,
            label: 'Daily Task Templates',
            value: '',
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              useSafeArea: true,
              builder: (_) => const TaskTemplatesSheet(),
            ),
          ),
          _InfoRow(icon: Icons.sell_rounded, label: 'Sale Products', value: '', onTap: () => openLookup('saleProducts', 'Sale Products')),
          _InfoRow(icon: Icons.payment_rounded, label: 'Payment Methods', value: '', onTap: () => openLookup('paymentMethods', 'Payment Methods')),
          _InfoRow(icon: Icons.bug_report_rounded, label: 'Diseases / Conditions', value: '', onTap: () => openLookup('diseases', 'Diseases')),
          _InfoRow(icon: Icons.science_rounded, label: 'Mortality Causes', value: '', onTap: () => openLookup('mortalityCauses', 'Mortality Causes')),
          _InfoRow(icon: Icons.vaccines_rounded, label: 'Vaccine Admin Methods', value: '', onTap: () => openLookup('adminMethods', 'Admin Methods')),
          _InfoRow(icon: Icons.local_shipping_rounded, label: 'Suppliers', value: '', onTap: () => openLookup('suppliers', 'Suppliers')),
          _InfoRow(icon: Icons.straighten_rounded, label: 'Inventory Units', value: '', onTap: () => openLookup('inventoryUnits', 'Inventory Units')),
          _InfoRow(icon: Icons.grass_rounded, label: 'Feed Items', value: '', onTap: () => openLookup('inventoryFeeds', 'Feed Items')),
          _InfoRow(icon: Icons.build_rounded, label: 'Equipment Items', value: '', onTap: () => openLookup('inventoryEquipment', 'Equipment Items')),
          _InfoRow(icon: Icons.vaccines_rounded, label: 'Medication Items', value: '', onTap: () => openLookup('inventoryMedications', 'Medication Items')),
          SizedBox(height: context.r(20)),

          // Notifications section
          _SectionTitle('Notifications', context),
          SizedBox(height: context.r(8)),
          _ToggleRow(
            icon: Icons.notifications_rounded,
            label: 'Health Alerts',
            sub: 'Vaccination reminders and overdue notices',
            value: settings['alerts'] ?? true,
            onChanged: (_) => notifier.toggle('alerts'),
          ),
          _ToggleRow(
            icon: Icons.task_alt_rounded,
            label: 'Daily Task Reminders',
            sub: 'Morning, midday, and evening task nudges',
            value: settings['tasks'] ?? true,
            onChanged: (_) => notifier.toggle('tasks'),
          ),
          _ToggleRow(
            icon: Icons.inventory_2_rounded,
            label: 'Low Stock Alerts',
            sub: 'When feed or supplies drop below threshold',
            value: settings['stock'] ?? true,
            onChanged: (_) => notifier.toggle('stock'),
          ),
          SizedBox(height: context.r(20)),

          // Data section
          _SectionTitle('Data & Sync', context),
          SizedBox(height: context.r(8)),
          _ToggleRow(
            icon: Icons.cloud_sync_rounded,
            label: 'Auto Sync',
            sub: 'Sync data when connected to internet',
            value: settings['sync'] ?? true,
            onChanged: (_) => notifier.toggle('sync'),
          ),
          _InfoRow(
            icon: Icons.sync_rounded,
            label: 'Sync Now',
            value: syncValue,
            onTap: sync.isSyncing ? null : () => ref.read(syncProvider.notifier).syncNow(),
          ),
          if (sync.error != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(8)),
              child: Text('Sync failed: ${sync.error}',
                  style: TextStyle(fontSize: context.sp(11), color: AppColors.red)),
            ),
          SizedBox(height: context.r(20)),

          // App info section
          _SectionTitle('App', context),
          SizedBox(height: context.r(8)),
          _InfoRow(icon: Icons.info_rounded, label: 'Version', value: '1.0.0'),
          _InfoRow(icon: Icons.policy_rounded, label: 'Privacy Policy', value: ''),
          _InfoRow(icon: Icons.help_rounded, label: 'Help & Support', value: ''),
          SizedBox(height: context.r(20)),

          // Logout
          GestureDetector(
            onTap: () => ref.read(authProvider.notifier).logout(),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: context.r(14)),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.redBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, color: AppColors.red, size: context.r(18)),
                  SizedBox(width: context.r(8)),
                  Text('Sign Out',
                      style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w700, color: AppColors.red)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _SectionTitle(String title, BuildContext context) {
  return Text(title,
      style: TextStyle(
          fontSize: context.sp(11),
          fontWeight: FontWeight.w700,
          color: AppColors.n500,
          letterSpacing: 0.6));
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label, sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon, required this.label, required this.sub,
    required this.value, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(12)),
      decoration: const BoxDecoration(color: AppColors.n100),
      child: Row(
        children: [
          Icon(icon, size: context.r(18), color: AppColors.primary),
          SizedBox(width: context.r(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.n900)),
                const SizedBox(height: 1),
                Text(sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: context.sp(10), color: AppColors.n500)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final VoidCallback? onTap;

  const _InfoRow({required this.icon, required this.label, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 1),
        padding: EdgeInsets.symmetric(horizontal: context.r(14), vertical: context.r(13)),
        decoration: const BoxDecoration(color: AppColors.n100),
        child: Row(
          children: [
            Icon(icon, size: context.r(18), color: onTap != null ? AppColors.primary : AppColors.n500),
            SizedBox(width: context.r(12)),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w600, color: AppColors.n900)),
            ),
            if (value.isNotEmpty)
              Text(value, style: TextStyle(fontSize: context.sp(12), color: AppColors.n400))
            else
              Icon(Icons.chevron_right_rounded, color: AppColors.n400, size: context.r(18)),
          ],
        ),
      ),
    );
  }
}
