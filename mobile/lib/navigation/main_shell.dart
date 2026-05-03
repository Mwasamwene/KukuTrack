import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive.dart';
import '../screens/dashboard/home_screen.dart';
import '../screens/farms/farms_screen.dart';
import '../screens/tasks/tasks_screen.dart';
import '../screens/production/production_screen.dart';
import '../screens/sales/sales_screen.dart';
import '../screens/health/health_screen.dart';
import '../screens/inventory/inventory_screen.dart';
import '../screens/settings/settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _screens = [
    HomeScreen(),
    FarmsScreen(),
    TasksScreen(),
    ProductionScreen(),
    SalesScreen(),
    HealthScreen(),
    InventoryScreen(),
    SettingsScreen(),
  ];

  static const _navItems = [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.store_rounded, label: 'Farms'),
    _NavItem(icon: Icons.task_alt_rounded, label: 'Tasks'),
    _NavItem(icon: Icons.insights_rounded, label: 'Produce'),
    _NavItem(icon: Icons.receipt_long_rounded, label: 'Sales'),
    _NavItem(icon: Icons.favorite_rounded, label: 'Health'),
    _NavItem(icon: Icons.inventory_2_rounded, label: 'Stock'),
    _NavItem(icon: Icons.more_horiz_rounded, label: 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    // Scale icon and label sizes for narrow screens (8 items in a row)
    final iconSize = context.r(20);
    final selectedFontSize = context.sp(9.5);
    final unselectedFontSize = context.sp(9);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.n100)),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          iconSize: iconSize,
          selectedLabelStyle: TextStyle(fontSize: selectedFontSize, fontWeight: FontWeight.w700),
          unselectedLabelStyle: TextStyle(fontSize: unselectedFontSize),
          items: _navItems
              .map((n) => BottomNavigationBarItem(icon: Icon(n.icon), label: n.label))
              .toList(),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
