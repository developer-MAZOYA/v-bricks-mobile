import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final items = <_MoreItem>[
      if (auth.can(Permission.productView))
        const _MoreItem('Products', Icons.category_outlined, '/products'),
      if (auth.can(Permission.supplierView))
        const _MoreItem('Suppliers', Icons.business_outlined, '/suppliers'),
      if (auth.can(Permission.purchaseView))
        const _MoreItem(
          'Purchases',
          Icons.shopping_cart_outlined,
          '/purchases',
        ),
      if (auth.can(Permission.stockView))
        const _MoreItem('Stock Movements', Icons.swap_vert, '/stock-movements'),
      if (auth.can(Permission.productionView))
        const _MoreItem(
          'Production',
          Icons.precision_manufacturing_outlined,
          '/production-batches',
        ),
      if (auth.can(Permission.employeeView))
        const _MoreItem('Employees', Icons.badge_outlined, '/employees'),
      if (auth.can(Permission.driverView))
        const _MoreItem('Drivers', Icons.drive_eta_outlined, '/drivers'),
      if (auth.can(Permission.salaryTypeView))
        const _MoreItem('Salary Types', Icons.wallet_outlined, '/salary-types'),
      if (auth.can(Permission.salaryPay))
        const _MoreItem(
          'Salary Payments',
          Icons.payments_outlined,
          '/salary-payments',
        ),
      if (auth.can(Permission.expenditureView))
        const _MoreItem('Expenses', Icons.receipt_long_outlined, '/expenses'),
      if (auth.can(Permission.userView))
        const _MoreItem('Users', Icons.shield_outlined, '/users'),
      if (auth.can(Permission.userCreate))
        const _MoreItem('Invitations', Icons.mail_outline, '/invitations'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('All modules')),
      body: items.isEmpty
          ? const Center(child: Text('Nothing available for your role'))
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => ListTile(
                leading: Icon(items[i].icon),
                title: Text(items[i].label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(items[i].route),
              ),
            ),
    );
  }
}

class _MoreItem {
  final String label;
  final IconData icon;
  final String route;
  const _MoreItem(this.label, this.icon, this.route);
}
