import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/profile_screen.dart';
import '../../features/dashboard/dashboard_router.dart';
import '../../features/orders/order_list_screen.dart';
import '../../features/orders/order_detail_screen.dart';
import '../../features/orders/order_form_screen.dart';
import '../../features/customers/customer_list_screen.dart';
import '../../features/raw_materials/raw_material_list_screen.dart';
import '../../features/products/product_list_screen.dart';
import '../../features/suppliers/supplier_list_screen.dart';
import '../../features/purchases/purchase_list_screen.dart';
import '../../features/purchases/purchase_form_screen.dart';
import '../../features/stock_movements/stock_movement_list_screen.dart';
import '../../features/production_batches/production_batch_list_screen.dart';
import '../../features/employees/employee_list_screen.dart';
import '../../features/drivers/driver_list_screen.dart';
import '../../features/salary/salary_types_screen.dart';
import '../../features/salary/salary_payment_screen.dart';
import '../../features/expenses/expense_list_screen.dart';
import '../../features/users/user_list_screen.dart';
import '../../features/users/invitation_list_screen.dart';
import '../../features/more/more_screen.dart';
import '../auth/auth_service.dart';
import '../native/push_service.dart';
import 'app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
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
          GoRoute(
            path: '/dashboard',
            builder: (_, __) => const DashboardRouter(),
          ),
          GoRoute(path: '/orders', builder: (_, __) => const OrderListScreen()),
          GoRoute(
            path: '/orders/new',
            builder: (_, __) => const OrderFormScreen(),
          ),
          GoRoute(
            path: '/orders/:id',
            builder: (_, state) {
              final id = int.parse(state.pathParameters['id']!);
              return OrderDetailScreen(orderId: id);
            },
          ),
          GoRoute(
            path: '/customers',
            builder: (_, __) => const CustomerListScreen(),
          ),
          GoRoute(
            path: '/raw-materials',
            builder: (_, __) => const RawMaterialListScreen(),
          ),
          GoRoute(
            path: '/products',
            builder: (_, __) => const ProductListScreen(),
          ),
          GoRoute(
            path: '/suppliers',
            builder: (_, __) => const SupplierListScreen(),
          ),
          GoRoute(
            path: '/purchases',
            builder: (_, __) => const PurchaseListScreen(),
          ),
          GoRoute(
            path: '/purchases/new',
            builder: (_, __) => const PurchaseFormScreen(),
          ),
          GoRoute(
            path: '/stock-movements',
            builder: (_, __) => const StockMovementListScreen(),
          ),
          GoRoute(
            path: '/production-batches',
            builder: (_, __) => const ProductionBatchListScreen(),
          ),
          GoRoute(
            path: '/employees',
            builder: (_, __) => const EmployeeListScreen(),
          ),
          GoRoute(
            path: '/drivers',
            builder: (_, __) => const DriverListScreen(),
          ),
          GoRoute(
            path: '/salary-types',
            builder: (_, __) => const SalaryTypesScreen(),
          ),
          GoRoute(
            path: '/salary-payments',
            builder: (_, __) => const SalaryPaymentScreen(),
          ),
          GoRoute(
            path: '/expenses',
            builder: (_, __) => const ExpenseListScreen(),
          ),
          GoRoute(path: '/users', builder: (_, __) => const UserListScreen()),
          GoRoute(
            path: '/invitations',
            builder: (_, __) => const InvitationListScreen(),
          ),
          GoRoute(path: '/more', builder: (_, __) => const MoreScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
  // Deep-link from push notifications
  ref.listen<String?>(PushNavigationBus.instance.route, (_, route) {
    if (route != null && route.isNotEmpty) {
      router.push(route);
    }
  });
  return router;
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}
