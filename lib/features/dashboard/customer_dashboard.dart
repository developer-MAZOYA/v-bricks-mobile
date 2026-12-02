import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dashboard_api.dart';
import '../../core/api/order_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/dashboard_header.dart';
import '../../shared/widgets/responsive_kpi_grid.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/order_tile.dart';

class CustomerDashboard extends ConsumerStatefulWidget {
  const CustomerDashboard({super.key});

  @override
  ConsumerState<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends ConsumerState<CustomerDashboard> {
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
      try {
        _orders = await orderApi.mine();
      } catch (_) {
        _orders = [];
      }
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

    final pending = _orders
        .where(
          (o) =>
              o.status != OrderStatus.paid && o.status != OrderStatus.cancelled,
        )
        .toList();

    final outstanding = _orders.fold(0.0, (sum, order) => sum + order.balance);

    final paidCount = _orders.where((o) => o.status == OrderStatus.paid).length;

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
                    subtitle: 'Your orders and balance',
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: ResponsiveKpiGrid(
                    children: [
                      KpiCard(
                        label: 'Total orders',
                        value: '${_orders.length}',
                        tone: KpiTone.blue,
                        icon: Icons.shopping_bag_outlined,
                      ),
                      KpiCard(
                        label: 'Pending',
                        value: '${pending.length}',
                        tone: KpiTone.yellow,
                        icon: Icons.pending_actions_rounded,
                      ),
                      KpiCard(
                        label: 'Outstanding',
                        value: tzs(outstanding),
                        tone: outstanding > 0 ? KpiTone.red : KpiTone.green,
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                      KpiCard(
                        label: 'Paid orders',
                        value: '$paidCount',
                        tone: KpiTone.green,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Container(
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: outstanding > 0
                            ? [
                                colors.tertiary,
                                colors.tertiary.withValues(alpha: 0.82),
                              ]
                            : [
                                colors.primary,
                                colors.primary.withValues(alpha: 0.82),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              outstanding > 0
                                  ? Icons.account_balance_wallet_outlined
                                  : Icons.verified_rounded,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              outstanding > 0
                                  ? 'Outstanding balance'
                                  : 'Account balance',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: outstanding),
                          duration: const Duration(milliseconds: 850),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) {
                            return Text(
                              tzs(value),
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          outstanding > 0
                              ? 'Please settle your outstanding balance at the office.'
                              : 'You have no outstanding balance. Thank you for your payments.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(child: SectionHeader(title: 'My orders')),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_orders.length} total',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 30,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 62,
                            width: 62,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 30,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'No orders yet',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Your orders will appear here once they have been created.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._orders.map(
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
