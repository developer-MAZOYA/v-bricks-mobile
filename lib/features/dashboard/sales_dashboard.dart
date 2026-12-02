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
    final colors = theme.colorScheme;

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
        .fold(0.0, (sum, order) => sum + order.amountPaid);

    final outstanding = unpaid.fold<double>(
      0,
      (sum, order) => sum + order.balance,
    );

    return RefreshIndicator(
      onRefresh: _load,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: DashboardHeader(
                    name: auth.user!.fullName.split(' ').first,
                    subtitle: 'Your sales snapshot',
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.trending_up_rounded,
                            color: colors.primary,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Paid sales this month',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onPrimaryContainer.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: paidThisMonth),
                                duration: const Duration(milliseconds: 850),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                  return Text(
                                    tzs(value),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: colors.onPrimaryContainer,
                                        ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_upward_rounded, color: colors.primary),
                      ],
                    ),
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
                        icon: Icons.shopping_bag_outlined,
                      ),
                      KpiCard(
                        label: 'Unpaid orders',
                        value: '${unpaid.length}',
                        hint: tzs(outstanding),
                        tone: KpiTone.yellow,
                        icon: Icons.pending_actions_rounded,
                      ),
                      KpiCard(
                        label: 'Paid this month',
                        value: tzs(paidThisMonth),
                        tone: KpiTone.green,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      KpiCard(
                        label: 'Customers',
                        value: '${_customers.length}',
                        tone: KpiTone.gray,
                        icon: Icons.people_alt_outlined,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: () => context.push('/orders/new'),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Create new order',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),

                if (unpaid.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(child: SectionHeader(title: 'Unpaid orders')),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.errorContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${unpaid.length} pending',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...unpaid
                      .take(5)
                      .map(
                        (order) => OrderTile(
                          order: order,
                          customerName: _customerName(order.customerId),
                        ),
                      ),
                  const SizedBox(height: 12),
                ],

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'Recent orders'),
                ),

                if (_orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 42,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No orders yet',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Your recent customer orders will appear here.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._orders
                      .take(8)
                      .map(
                        (order) => OrderTile(
                          order: order,
                          customerName: _customerName(order.customerId),
                        ),
                      ),
              ],
            ),
    );
  }
}
