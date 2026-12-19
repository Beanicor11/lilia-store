import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/customer.dart';
import 'models/product.dart';
import 'models/product_sale.dart';
import 'models/store_profile.dart';
import 'screens/inventory_screen.dart';
import 'screens/sales_screen.dart';
import 'screens/sold_today_screen.dart';
import 'screens/utang_screen.dart';
import 'services/inventory_service.dart';
import 'services/product_sales_service.dart';
import 'services/utang_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme_controller.dart';
import 'widgets/store_ui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.profile});

  final StoreProfile profile;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _OverviewTab(
        profile: widget.profile,
        onNavigate: (index) => setState(() => _selectedIndex = index),
      ),
      UtangScreen(recordedByName: widget.profile.fullName),
      const InventoryScreen(),
      SoldTodayScreen(recordedByName: widget.profile.fullName),
      SalesScreen(recordedByName: widget.profile.fullName),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/branding/lilia_store_icon.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Lilia Store'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(
              appThemeController.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: appThemeController.toggle,
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => Supabase.instance.client.auth.signOut(),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Utang',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag_rounded),
            label: 'Sold Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale_rounded),
            label: 'Sales',
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.profile, required this.onNavigate});

  final StoreProfile profile;
  final ValueChanged<int> onNavigate;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StoreSurfaceCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(Icons.person_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName.isEmpty
                          ? 'Store Manager'
                          : profile.fullName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.role.toUpperCase()} • Live Sync Active',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const StoreStatusPill(
                label: 'LIVE',
                foreground: AppColors.success,
                background: AppColors.successSoft,
                icon: Icons.circle,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<ProductSale>>(
          stream: ProductSalesService.instance.watchProductSales(),
          builder: (context, snapshot) {
            final sales = snapshot.data ?? [];
            final todaySales = sales.where((s) => _isSameDay(s.saleDate, now));
            final totalToday = todaySales.fold<double>(
              0,
              (sum, s) => sum + s.totalAmount,
            );

            return StoreSurfaceCard(
              onTap: () => onNavigate(3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Today's Total Sales",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        formatDateShort(now),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatPeso(totalToday),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap to view or record products sold today →',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StreamBuilder<List<Customer>>(
                stream: UtangService.instance.watchCustomers(),
                builder: (context, snapshot) {
                  final customers = snapshot.data ?? [];
                  final activeCount =
                      customers.where((c) => c.hasActiveUtang).length;
                  final totalUtang = customers.fold<double>(
                    0,
                    (sum, c) => sum + c.totalBalance,
                  );
                  return StoreSurfaceCard(
                    onTap: () => onNavigate(1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.warning,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Active Utang',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatPeso(totalUtang),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$activeCount customers',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StreamBuilder<List<Product>>(
                stream: InventoryService.instance.watchProducts(),
                builder: (context, snapshot) {
                  final products = snapshot.data ?? [];
                  final lowStock = products.where((p) => p.isLowStock).length;
                  final expiring = products
                      .where((p) => p.isExpiringSoon || p.isExpired)
                      .length;
                  return StoreSurfaceCard(
                    onTap: () => onNavigate(2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.inventory_2_rounded,
                          color: AppColors.info,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Inventory',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${products.length} items',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$lowStock low • $expiring exp',
                          style: TextStyle(
                            fontSize: 12,
                            color: (lowStock + expiring) > 0
                                ? AppColors.error
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
