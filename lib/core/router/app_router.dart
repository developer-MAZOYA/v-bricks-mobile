import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/profile_screen.dart';
import '../../features/dashboard/dashboard_router.dart';
import '../../features/orders/order_list_screen.dart';
import '../../features/orders/order_detail_screen.dart';
import '../../features/orders/order_form_screen.dart';
import '../../features/customers/customer_list_screen.dart';
import '../../features/raw_materials/raw_material_list_screen.dart';
import '../../features/purchases/purchase_list_screen.dart';
import '../../features/purchases/purchase_form_screen.dart';
import '../../features/stock_movements/stock_movement_form_screen.dart';
import '../auth/auth_service.dart';
import 'app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) {
      final loggedIn = ref.read(authProvider).isLoggedIn;
      final onLogin = state.matchedLocation == '/login';
      if (!loggedIn && !onLogin) return '/login';
      if (loggedIn && onLogin) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const DashboardRouter()),
          GoRoute(path: '/orders', builder: (_, __) => const OrderListScreen()),
          GoRoute(path: '/orders/new', builder: (_, __) => const OrderFormScreen()),
          GoRoute(
            path: '/orders/:id',
            builder: (_, state) {
              final id = int.parse(state.pathParameters['id']!);
              return OrderDetailScreen(orderId: id);
            },
          ),
          GoRoute(path: '/customers', builder: (_, __) => const CustomerListScreen()),
          GoRoute(path: '/raw-materials', builder: (_, __) => const RawMaterialListScreen()),
          GoRoute(path: '/purchases', builder: (_, __) => const PurchaseListScreen()),
          GoRoute(path: '/purchases/new', builder: (_, __) => const PurchaseFormScreen()),
          GoRoute(path: '/stock-movements/new', builder: (_, __) => const StockMovementFormScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}
