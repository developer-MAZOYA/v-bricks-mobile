import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dashboard_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/dashboard_header.dart';
import '../../shared/widgets/responsive_kpi_grid.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/alert_tile.dart';

class ExecDashboard extends ConsumerStatefulWidget {
  const ExecDashboard({super.key});

  @override
  ConsumerState<ExecDashboard> createState() => _ExecDashboardState();
}

class _ExecDashboardState extends ConsumerState<ExecDashboard> {
  bool _loading = true;
  List<Order> _orders = [];
  List<Customer> _customers = [];
  List<RawMaterial> _lowStock = [];
  List<dynamic> _expenditures = [];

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
        dashboardApi.rawMaterials(),
        dashboardApi.expenditures(),
      ]);

      _orders = results[0] as List<Order>;
      _customers = results[1] as List<Customer>;
      _lowStock = (results[2] as List<RawMaterial>)
          .where((m) => m.lowStock)
          .toList();
      _expenditures = results[3];
    } catch (_) {}

    if (mounted) setState(() => _loading = false);
  }

  double _revenueMonth() {
    final now = DateTime.now();
    return _orders
        .where(
          (o) =>
              o.status == OrderStatus.paid &&
              o.orderDate != null &&
              o.orderDate!.year == now.year &&
              o.orderDate!.month == now.month,
        )
        .fold(0.0, (s, o) => s + o.amountPaid);
  }

  double _expensesMonth() {
    final now = DateTime.now();
    double total = 0;

    for (final e in _expenditures) {
      final d = e['expenseDate'];
      if (d == null) continue;

      final dt = DateTime.tryParse(d);
      if (dt != null && dt.year == now.year && dt.month == now.month) {
        total += (e['amount'] as num).toDouble();
      }
    }

    return total;
  }

  String _customerName(int id) => _customers
      .firstWhere(
        (c) => c.id == id,
        orElse: () => Customer(id: id, name: '#$id'),
      )
      .name;

  Color _statusColor(BuildContext context, OrderStatus status) {
    final colors = Theme.of(context).colorScheme;

    switch (status) {
      case OrderStatus.paid:
        return const Color(0xFF23845B);
      case OrderStatus.cancelled:
        return colors.error;
      default:
        return const Color(0xFFD99527);
    }
  }

  Widget _buildRecentOrder(BuildContext context, Order order, int index) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _statusColor(context, order.status);
    final statusLabel = order.status.name.replaceAll('_', ' ').toUpperCase();

    return TweenAnimationBuilder<double>(
      key: ValueKey(order.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index * 90)),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - progress)),
            child: child,
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: colors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order.id}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _customerName(order.customerId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  tzs(order.totalAmount),
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, size: 25, color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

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

    final unpaidAmount = unpaid.fold(0.0, (s, o) => s + o.balance);

    return RefreshIndicator(
      onRefresh: _load,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: DashboardHeader(
                    name: auth.user!.fullName.split(' ').first,
                    subtitle: 'Here is how your business is doing today.',
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.insights_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Business overview',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ResponsiveKpiGrid(
                    children: [
                      KpiCard(
                        label: 'Revenue (month)',
                        value: tzs(_revenueMonth()),
                        hint: 'Paid orders',
                        tone: KpiTone.green,
                        icon: Icons.trending_up_rounded,
                      ),
                      KpiCard(
                        label: 'Unpaid orders',
                        value: '${unpaid.length}',
                        hint: tzs(unpaidAmount),
                        tone: KpiTone.yellow,
                        icon: Icons.receipt_long_rounded,
                      ),
                      KpiCard(
                        label: 'Low stock',
                        value: '${_lowStock.length}',
                        hint: 'Materials need restock',
                        tone: KpiTone.red,
                        icon: Icons.inventory_2_rounded,
                      ),
                      KpiCard(
                        label: 'Expenses (month)',
                        value: tzs(_expensesMonth()),
                        hint: 'Recorded expenses',
                        tone: KpiTone.blue,
                        icon: Icons.account_balance_wallet_rounded,
                      ),
                    ],
                  ),
                ),

                if (_lowStock.isNotEmpty || unpaid.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 22, 16, 5),
                    child: SectionHeader(title: 'Attention needed'),
                  ),
                  if (_lowStock.isNotEmpty)
                    ..._lowStock.map(
                      (m) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: AlertTile(
                          title: 'Low stock: ${m.name}',
                          detail:
                              '${m.currentStock} / reorder at ${m.reorderLevel}',
                          severity: m.currentStock == 0
                              ? AlertSeverity.danger
                              : AlertSeverity.warning,
                        ),
                      ),
                    ),
                  if (unpaid.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AlertTile(
                        title: '${unpaid.length} unpaid orders',
                        detail: '${tzs(unpaidAmount)} outstanding',
                        severity: AlertSeverity.warning,
                      ),
                    ),
                ],

                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 18, 16, 5),
                  child: SectionHeader(title: 'Recent orders'),
                ),

                if (_orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildEmptyState(
                      context,
                      icon: Icons.receipt_long_outlined,
                      title: 'No orders yet',
                      subtitle: 'New business orders will appear here when available.',
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: _orders
                          .take(3)
                          .toList()
                          .asMap()
                          .entries
                          .map(
                            (entry) => _buildRecentOrder(
                              context,
                              entry.value,
                              entry.key,
                            ),
                          )
                          .toList(),
                    ),
                  ),
              ],
            ),
    );
  }
}
