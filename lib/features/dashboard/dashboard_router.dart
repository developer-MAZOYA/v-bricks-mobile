import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_service.dart';
import 'exec_dashboard.dart';
import 'sales_dashboard.dart';
import 'store_dashboard.dart';
import 'driver_dashboard.dart';
import 'customer_dashboard.dart';

class DashboardRouter extends ConsumerWidget {
  const DashboardRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    switch (role) {
      case 'BOSS':
      case 'ADMIN':
      case 'MANAGER':
        return const ExecDashboard();
      case 'SALESMAN':
        return const SalesDashboard();
      case 'STOREKEEPER':
        return const StoreDashboard();
      case 'DRIVER':
        return const DriverDashboard();
      case 'CUSTOMER':
        return const CustomerDashboard();
      default:
        return const Center(child: Text('No dashboard for your role'));
    }
  }
}
