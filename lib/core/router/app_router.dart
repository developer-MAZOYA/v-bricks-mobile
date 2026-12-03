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
import '../../features/stock_movements/stock_movement_form_screen.dart';
import '../../features/production_batches/production_batch_list_screen.dart';
import '../../features/employees/employee_list_screen.dart';
import '../../features/drivers/driver_list_screen.dart';
import '../../features/salary/salary_types_screen.dart';
import '../../features/salary/salary_payment_screen.dart';
import '../../features/expenses/expense_list_screen.dart';
import '../../features/users/user_list_screen.dart';
import '../../features/reports/reports_screen.dart';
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
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, _) => const DashboardRouter(),
          ),
          GoRoute(path: '/orders', builder: (_, _) => const OrderListScreen()),
          GoRoute(
            path: '/orders/new',
            builder: (_, _) => const OrderFormScreen(),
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
            builder: (_, _) => const CustomerListScreen(),
          ),
          GoRoute(
            path: '/raw-materials',
            builder: (_, _) => const RawMaterialListScreen(),
          ),
          GoRoute(
            path: '/products',
            builder: (_, _) => const ProductListScreen(),
          ),
          GoRoute(
            path: '/suppliers',
            builder: (_, _) => const SupplierListScreen(),
          ),
          GoRoute(
            path: '/purchases',
            builder: (_, _) => const PurchaseListScreen(),
          ),
          GoRoute(
            path: '/purchases/new',
            builder: (_, _) => const PurchaseFormScreen(),
          ),
          GoRoute(
            path: '/stock-movements',
            builder: (_, _) => const StockMovementListScreen(),
          ),
          GoRoute(
            path: '/stock-movements/new',
            builder: (_, _) => const StockMovementFormScreen(),
          ),
          GoRoute(
            path: '/production-batches',
            builder: (_, _) => const ProductionBatchListScreen(),
          ),
          GoRoute(
            path: '/employees',
            builder: (_, _) => const EmployeeListScreen(),
          ),
          GoRoute(
            path: '/drivers',
            builder: (_, _) => const DriverListScreen(),
          ),
          GoRoute(
            path: '/salary-types',
            builder: (_, _) => const SalaryTypesScreen(),
          ),
          GoRoute(
            path: '/salary-payments',
            builder: (_, _) => const SalaryPaymentScreen(),
          ),
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const ExpenseListScreen(),
          ),
          GoRoute(path: '/users', builder: (_, _) => const UserListScreen()),
          GoRoute(
            path: '/invitations',
            builder: (_, _) => const InvitationListScreen(),
          ),
          GoRoute(path: '/more', builder: (_, _) => const MoreScreen()),
          GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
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
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}
