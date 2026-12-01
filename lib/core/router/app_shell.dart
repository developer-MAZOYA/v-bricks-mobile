import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_service.dart';
import '../theme/theme_controller.dart';

class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    if (!auth.isLoggedIn || auth.user == null) {
      return const SizedBox.shrink();
    }

    final user = auth.user!;
    final tabs = _tabsForRole(user.role);
    final location = GoRouterState.of(context).uri.path;

    final selectedIndex = _selectedIndex(tabs, location);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'VIBRATEDBRICKS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              selectedIndex >= 0 ? tabs[selectedIndex].label : 'Workspace',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: () => ref.read(themeProvider.notifier).toggle(),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => RotationTransition(
                turns: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Icon(
                themeMode == ThemeMode.dark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                key: ValueKey(themeMode),
              ),
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            tooltip: 'Account menu',
            offset: const Offset(0, 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colors.outlineVariant),
            ),
            color: colors.surface,
            onSelected: (value) {
              if (value == 'profile') {
                context.go('/profile');
              } else if (value == 'logout') {
                ref.read(authProvider.notifier).logout();
              }
            },
            itemBuilder: (menuContext) => [
              PopupMenuItem<String>(
                enabled: false,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: SizedBox(
                  width: 205,
                  child: Row(
                    children: [
                      _Avatar(name: user.fullName, size: 42),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              user.role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuItem<String>(
                value: 'profile',
                height: 44,
                child: const Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 19),
                    SizedBox(width: 11),
                    Text('My profile'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                height: 44,
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 19, color: colors.error),
                    const SizedBox(width: 11),
                    Text(
                      'Sign out',
                      style: TextStyle(
                        color: colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 16),
              child: _Avatar(name: user.fullName, size: 36),
            ),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: tabs.length > 1
          ? SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: NavigationBar(
                  height: 68,
                  backgroundColor: colors.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
                  indicatorColor: colors.primary.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  ),
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: (index) {
                    context.go(tabs[index].route);
                  },
                  destinations: tabs.map((tab) {
                    return NavigationDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: tab.label,
                    );
                  }).toList(),
                ),
              ),
            )
          : null,
    );
  }

  int _selectedIndex(List<_Tab> tabs, String location) {
    for (var i = 0; i < tabs.length; i++) {
      if (location == tabs[i].route) return i;
    }

    if (location.startsWith('/orders/')) {
      final ordersIndex = tabs.indexWhere((tab) => tab.route == '/orders');
      if (ordersIndex >= 0) return ordersIndex;
    }

    if (location.startsWith('/purchases/')) {
      final purchasesIndex = tabs.indexWhere(
        (tab) => tab.route == '/purchases',
      );
      if (purchasesIndex >= 0) return purchasesIndex;
    }

    if (location == '/stock-movements/new') {
      final stockIndex = tabs.indexWhere(
        (tab) => tab.route == '/raw-materials',
      );
      if (stockIndex >= 0) return stockIndex;
    }

    return tabs.indexWhere((tab) => tab.route == '/dashboard');
  }

  List<_Tab> _tabsForRole(String role) {
    switch (role) {
      case 'BOSS':
      case 'ADMIN':
      case 'MANAGER':
        return const [
          _Tab(
            'Home',
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            '/dashboard',
          ),
          _Tab(
            'Orders',
            Icons.receipt_long_outlined,
            Icons.receipt_long_rounded,
            '/orders',
          ),
          _Tab(
            'Stock',
            Icons.inventory_2_outlined,
            Icons.inventory_2_rounded,
            '/raw-materials',
          ),
          _Tab(
            'Profile',
            Icons.person_outline_rounded,
            Icons.person_rounded,
            '/profile',
          ),
        ];
      case 'SALESMAN':
        return const [
          _Tab(
            'Home',
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            '/dashboard',
          ),
          _Tab(
            'Orders',
            Icons.receipt_long_outlined,
            Icons.receipt_long_rounded,
            '/orders',
          ),
          _Tab(
            'Customers',
            Icons.people_outline_rounded,
            Icons.people_rounded,
            '/customers',
          ),
          _Tab(
            'Profile',
            Icons.person_outline_rounded,
            Icons.person_rounded,
            '/profile',
          ),
        ];
      case 'STOREKEEPER':
        return const [
          _Tab(
            'Home',
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            '/dashboard',
          ),
          _Tab(
            'Materials',
            Icons.inventory_2_outlined,
            Icons.inventory_2_rounded,
            '/raw-materials',
          ),
          _Tab(
            'Purchases',
            Icons.shopping_cart_outlined,
            Icons.shopping_cart_rounded,
            '/purchases',
          ),
          _Tab(
            'Profile',
            Icons.person_outline_rounded,
            Icons.person_rounded,
            '/profile',
          ),
        ];
      case 'DRIVER':
        return const [
          _Tab(
            'Deliveries',
            Icons.local_shipping_outlined,
            Icons.local_shipping_rounded,
            '/dashboard',
          ),
          _Tab(
            'Profile',
            Icons.person_outline_rounded,
            Icons.person_rounded,
            '/profile',
          ),
        ];
      case 'CUSTOMER':
        return const [
          _Tab(
            'Orders',
            Icons.shopping_bag_outlined,
            Icons.shopping_bag_rounded,
            '/dashboard',
          ),
          _Tab(
            'Profile',
            Icons.person_outline_rounded,
            Icons.person_rounded,
            '/profile',
          ),
        ];
      default:
        return const [
          _Tab(
            'Home',
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            '/dashboard',
          ),
        ];
    }
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final double size;

  const _Avatar({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        style: TextStyle(
          color: colors.onPrimaryContainer,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.34,
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    final values = parts.toList();
    if (values.length == 1) return values.first.substring(0, 1).toUpperCase();
    return (values.first.substring(0, 1) + values[1].substring(0, 1))
        .toUpperCase();
  }
}

class _Tab {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;

  const _Tab(this.label, this.icon, this.selectedIcon, this.route);
}
