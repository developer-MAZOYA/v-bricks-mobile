import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/dashboard_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/dashboard_header.dart';
import '../../shared/widgets/responsive_kpi_grid.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/order_tile.dart';

class SalesDashboard extends ConsumerStatefulWidget {
  const SalesDashboard({super.key});
  @override
  ConsumerState<SalesDashboard> createState() => _SalesDashboardState();
}

class _SalesDashboardState extends ConsumerState<SalesDashboard> {
  bool _loading = true;
  List<Order> _orders = [];
  List<Customer> _customers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        dashboardApi.orders(),
        dashboardApi.customers(),
      ]);
      _orders = results[0] as List<Order>;
      _customers = results[1] as List<Customer>;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _customerName(int id) => _customers
      .firstWhere(
        (c) => c.id == id,
        orElse: () => Customer(id: id, name: '#$id'),
      )
      .name;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final unpaid = _orders
        .where(
          (o) =>
              o.status != OrderStatus.paid && o.status != OrderStatus.cancelled,
        )
        .toList();
    final today = DateTime.now();
    final ordersToday = _orders
        .where(
          (o) =>
              o.orderDate != null &&
              o.orderDate!.day == today.day &&
              o.orderDate!.month == today.month &&
              o.orderDate!.year == today.year,
        )
        .toList();
    final paidThisMonth = _orders
        .where(
          (o) =>
              o.status == OrderStatus.paid &&
              o.orderDate != null &&
              o.orderDate!.year == today.year &&
              o.orderDate!.month == today.month,
        )
        .fold(0.0, (s, o) => s + o.amountPaid);

    return RefreshIndicator(
      onRefresh: _load,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: DashboardHeader(
                    name: auth.user!.fullName.split(' ').first,
                    subtitle: 'Your sales snapshot',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ResponsiveKpiGrid(
                    children: [
                      KpiCard(
                        label: 'Orders today',
                        value: '${ordersToday.length}',
                        tone: KpiTone.blue,
                        icon: Icons.shopping_cart,
                      ),
                      KpiCard(
                        label: 'Unpaid',
                        value: '${unpaid.length}',
                        hint: tzs(
                          unpaid.fold<double>(
                            0.0,
                            (sum, order) => sum + order.balance,
                          ),
                        ),
                        tone: KpiTone.yellow,
                        icon: Icons.pending_actions,
                      ),
                      KpiCard(
                        label: 'Paid (month)',
                        value: tzs(paidThisMonth),
                        tone: KpiTone.green,
                        icon: Icons.check_circle,
                      ),
                      KpiCard(
                        label: 'Customers',
                        value: '${_customers.length}',
                        tone: KpiTone.gray,
                        icon: Icons.people,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('New Order'),
                      onPressed: () => context.push('/orders/new'),
                    ),
                  ),
                ),
                if (unpaid.isNotEmpty) ...[
                  SectionHeader(title: 'Unpaid orders'),
                  ...unpaid
                      .take(5)
                      .map(
                        (o) => OrderTile(
                          order: o,
                          customerName: _customerName(o.customerId),
                        ),
                      ),
                ],
                SectionHeader(title: 'Recent orders'),
                if (_orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'No orders yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ..._orders
                      .take(8)
                      .map(
                        (o) => OrderTile(
                          order: o,
                          customerName: _customerName(o.customerId),
                        ),
                      ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}
