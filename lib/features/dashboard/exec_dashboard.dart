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
import '../../shared/widgets/order_tile.dart';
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
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: DashboardHeader(
                    name: auth.user!.fullName.split(' ').first,
                    subtitle: 'Here is how your business is doing today.',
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
                        label: 'Revenue (month)',
                        value: tzs(_revenueMonth()),
                        tone: KpiTone.green,
                        icon: Icons.trending_up,
                      ),
                      KpiCard(
                        label: 'Unpaid orders',
                        value: '${unpaid.length}',
                        hint: tzs(unpaidAmount),
                        tone: KpiTone.yellow,
                        icon: Icons.receipt_long,
                      ),
                      KpiCard(
                        label: 'Low stock',
                        value: '${_lowStock.length}',
                        hint: 'materials need restock',
                        tone: KpiTone.red,
                        icon: Icons.warning_amber,
                      ),
                      KpiCard(
                        label: 'Expenses (month)',
                        value: tzs(_expensesMonth()),
                        tone: KpiTone.blue,
                        icon: Icons.money_off,
                      ),
                    ],
                  ),
                ),
                if (_lowStock.isNotEmpty || unpaid.isNotEmpty)
                  SectionHeader(title: 'Attention needed'),
                ..._lowStock.map(
                  (m) => AlertTile(
                    title: 'Low stock: ${m.name}',
                    detail: '${m.currentStock} / reorder at ${m.reorderLevel}',
                    severity: m.currentStock == 0
                        ? AlertSeverity.danger
                        : AlertSeverity.warning,
                  ),
                ),
                if (unpaid.isNotEmpty)
                  AlertTile(
                    title: '${unpaid.length} unpaid orders',
                    detail: '${tzs(unpaidAmount)} outstanding',
                    severity: AlertSeverity.warning,
                  ),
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
                      .take(5)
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
