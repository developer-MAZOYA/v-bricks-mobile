import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_service.dart';
import '../theme/theme_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    if (!auth.isLoggedIn || auth.user == null) {
      return const SizedBox.shrink();
    }

    final user = auth.user!;
    final tabs = _tabsForRole(auth);
    final location = GoRouterState.of(context).uri.path;

    final matchingIndex = tabs.indexWhere(
      (tab) => location == tab.route || location.startsWith('${tab.route}/'),
    );

    final selectedIndex = matchingIndex >= 0
        ? matchingIndex
        : _index.clamp(0, tabs.length - 1).toInt();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      tabs[selectedIndex].label,
                      key: ValueKey(tabs[selectedIndex].label),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  Text(
                    'VIBRATED BRICKS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.65,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 20,
              ),
              onPressed: () => ref.read(themeProvider.notifier).toggle(),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Account menu',
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) {
              if (value == 'profile') {
                context.go('/profile');
              } else if (value == 'logout') {
                ref.read(authProvider.notifier).logout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: SizedBox(
                  width: 220,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          user.role,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('My profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 20, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Sign out'),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 16),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  _initials(user.fullName),
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        reverseDuration: const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: KeyedSubtree(key: ValueKey(location), child: widget.child),
      ),
      bottomNavigationBar: tabs.length > 1
          ? Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.45),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDark ? 0.12 : 0.045,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: NavigationBar(
                  height: 68,
                  selectedIndex: selectedIndex,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  animationDuration: const Duration(milliseconds: 350),
                  onDestinationSelected: (index) {
                    setState(() => _index = index);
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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, 1).toUpperCase();
    }

    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  List<_Tab> _tabsForRole(AuthState auth) {
    switch (auth.user!.role) {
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
            'More',
            Icons.grid_view_outlined,
            Icons.grid_view_rounded,
            '/more',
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
            'More',
            Icons.grid_view_outlined,
            Icons.grid_view_rounded,
            '/more',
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
            'More',
            Icons.grid_view_outlined,
            Icons.grid_view_rounded,
            '/more',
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

class _Tab {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;

  const _Tab(this.label, this.icon, this.selectedIcon, this.route);
}
