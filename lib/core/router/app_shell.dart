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
    if (!auth.isLoggedIn) return const SizedBox.shrink();

    final tabs = _tabsForRole(auth);
    if (_index >= tabs.length) _index = 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[_index].label),
        actions: [
          IconButton(
            icon: Icon(
              ref.watch(themeProvider) == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: () => ref.read(themeProvider.notifier).toggle(),
          ),
          PopupMenuButton<String>(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                _initials(auth.user!.fullName),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            onSelected: (v) {
              if (v == 'logout') ref.read(authProvider.notifier).logout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.user!.fullName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      auth.user!.email,
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Role: ${auth.user!.role}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: widget.child,
      bottomNavigationBar: tabs.length > 1
          ? NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) {
                setState(() => _index = i);
                context.go(tabs[i].route);
              },
              destinations: tabs
                  .map(
                    (t) => NavigationDestination(
                      icon: Icon(t.icon),
                      label: t.label,
                    ),
                  )
                  .toList(),
            )
          : null,
    );
  }

  String _initials(String n) {
    final parts = n.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  List<_Tab> _tabsForRole(AuthState auth) {
    switch (auth.user!.role) {
      case 'BOSS':
      case 'ADMIN':
      case 'MANAGER':
        return const [
          _Tab('Home', Icons.dashboard, '/dashboard'),
          _Tab('Orders', Icons.receipt_long, '/orders'),
          _Tab('Stock', Icons.inventory_2, '/raw-materials'),
          _Tab('More', Icons.more_horiz, '/more'),
          _Tab('Profile', Icons.person, '/profile'),
        ];
      case 'SALESMAN':
        return const [
          _Tab('Home', Icons.dashboard, '/dashboard'),
          _Tab('Orders', Icons.receipt_long, '/orders'),
          _Tab('Customers', Icons.people, '/customers'),
          _Tab('More', Icons.more_horiz, '/more'),
          _Tab('Profile', Icons.person, '/profile'),
        ];
      case 'STOREKEEPER':
        return const [
          _Tab('Home', Icons.dashboard, '/dashboard'),
          _Tab('Materials', Icons.inventory_2, '/raw-materials'),
          _Tab('Purchases', Icons.shopping_cart, '/purchases'),
          _Tab('More', Icons.more_horiz, '/more'),
          _Tab('Profile', Icons.person, '/profile'),
        ];
      case 'DRIVER':
        return const [
          _Tab('Deliveries', Icons.local_shipping, '/dashboard'),
          _Tab('Profile', Icons.person, '/profile'),
        ];
      case 'CUSTOMER':
        return const [
          _Tab('Orders', Icons.shopping_bag, '/dashboard'),
          _Tab('Profile', Icons.person, '/profile'),
        ];
      default:
        return const [_Tab('Home', Icons.dashboard, '/dashboard')];
    }
  }
}

class _Tab {
  final String label;
  final IconData icon;
  final String route;
  const _Tab(this.label, this.icon, this.route);
}
