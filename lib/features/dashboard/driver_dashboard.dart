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

class DriverDashboard extends ConsumerStatefulWidget {
  const DriverDashboard({super.key});

  @override
  ConsumerState<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends ConsumerState<DriverDashboard> {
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

  Widget _deliveryDetail({
    required BuildContext context,
    required IconData icon,
    required String text,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(BuildContext context, OrderStatus status) {
    final colors = Theme.of(context).colorScheme;

    switch (status) {
      case OrderStatus.ready:
        return colors.primary;
      case OrderStatus.delivered:
      case OrderStatus.paid:
        return colors.tertiary;
      case OrderStatus.cancelled:
        return colors.error;
      default:
        return colors.secondary;
    }
  }

  Widget _deliveryCard(Order order, BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _statusColor(context, order.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${order.id}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _customerName(order.customerId),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      orderStatusLabel(order.status),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (order.deliveryAddress != null) ...[
              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: 0.5),
              ),
              _deliveryDetail(
                context: context,
                icon: Icons.location_on_outlined,
                text: order.deliveryAddress!,
              ),
            ],
            _deliveryDetail(
              context: context,
              icon: Icons.calendar_today_outlined,
              text: 'Delivery date: ${dateFmt(order.deliveryDate)}',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final uid = auth.user!.userId;

    final mine = _orders
        .where(
          (o) =>
              o.driverId == uid &&
              o.status != OrderStatus.paid &&
              o.status != OrderStatus.cancelled,
        )
        .toList();

    final ready = mine.where((o) => o.status == OrderStatus.ready).length;

    final inProgress = mine
        .where(
          (o) =>
              o.status == OrderStatus.inProduction ||
              o.status == OrderStatus.pending,
        )
        .length;

    final completed = _orders
        .where((o) => o.driverId == uid && o.status == OrderStatus.delivered)
        .length;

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
                    subtitle: 'Your deliveries',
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
                        label: 'Assigned',
                        value: '${mine.length}',
                        tone: KpiTone.blue,
                        icon: Icons.assignment_outlined,
                      ),
                      KpiCard(
                        label: 'Ready',
                        value: '$ready',
                        tone: KpiTone.green,
                        icon: Icons.local_shipping_outlined,
                      ),
                      KpiCard(
                        label: 'In progress',
                        value: '$inProgress',
                        tone: KpiTone.yellow,
                        icon: Icons.pending_actions_rounded,
                      ),
                      KpiCard(
                        label: 'Completed',
                        value: '$completed',
                        tone: KpiTone.gray,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  child: Row(
                    children: [
                      Expanded(child: SectionHeader(title: 'Your deliveries')),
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
                          '${mine.length} active',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (mine.isEmpty)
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
                              Icons.local_shipping_outlined,
                              size: 30,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'No deliveries assigned yet',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Your assigned deliveries will appear here when they are available.',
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: mine
                          .map((order) => _deliveryCard(order, context))
                          .toList(),
                    ),
                  ),
              ],
            ),
    );
  }
}
