import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/order_api.dart';
import '../../core/api/customer_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';
import '../../shared/widgets/order_tile.dart';

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen> {
  bool _loading = true;
  String? _error;

  List<Order> _orders = [];
  List<Customer> _customers = [];

  String _filter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final orders = await orderApi.list();

      if (!mounted) return;

      setState(() {
        _orders = orders;
        _loading = false;
      });

      _loadCustomers();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to load orders. Check your connection and try again.';
      });
    }
  }

  Future<void> _loadCustomers() async {
    try {
      final customers = await customerApi.list();

      if (!mounted) return;

      setState(() {
        _customers = customers;
      });
    } catch (_) {
      // Orders remain visible even if customer details cannot be loaded.
    }
  }

  String _customerName(int id) {
    return _customers
        .firstWhere(
          (customer) => customer.id == id,
          orElse: () => Customer(id: id, name: '#$id'),
        )
        .name;
  }

  List<Order> get _filtered {
    var list = _orders;

    if (_filter != 'all') {
      if (_filter == 'unpaid') {
        list = list
            .where(
              (order) =>
                  order.status != OrderStatus.paid &&
                  order.status != OrderStatus.cancelled,
            )
            .toList();
      } else {
        list = list
            .where((order) => orderStatusWire(order.status) == _filter)
            .toList();
      }
    }

    if (_search.isNotEmpty) {
      final query = _search.toLowerCase();

      list = list.where((order) {
        return order.id.toString().contains(query) ||
            _customerName(order.customerId).toLowerCase().contains(query);
      }).toList();
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canCreate = auth.can(Permission.orderCreate);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final orders = _filtered;

    final unpaidCount = _orders
        .where(
          (order) =>
              order.status != OrderStatus.paid &&
              order.status != OrderStatus.cancelled,
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 46,
                        width: 46,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          color: colors.primary,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order management',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Track orders and monitor their progress.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onPrimaryContainer.withValues(
                                  alpha: 0.78,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _OrderSummary(
                        icon: Icons.shopping_bag_outlined,
                        label: 'Total orders',
                        value: '${_orders.length}',
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OrderSummary(
                        icon: Icons.pending_actions_rounded,
                        label: 'Unpaid orders',
                        value: '$unpaidCount',
                        color: colors.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                TextField(
                  onChanged: (value) => setState(() => _search = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search order number or customer',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () => setState(() => _search = ''),
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    filled: true,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 13),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('All', 'all'),
                      _chip('Unpaid', 'unpaid'),
                      _chip('Pending', 'PENDING'),
                      _chip('Ready', 'READY'),
                      _chip('Paid', 'PAID'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _error != null
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 90),
                              Icon(
                                Icons.cloud_off_rounded,
                                size: 48,
                                color: colors.error,
                              ),
                              const SizedBox(height: 16),
                              Center(
                                child: Text(
                                  'Could not load orders',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                ),
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: FilledButton.icon(
                                  onPressed: _load,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Try again'),
                                ),
                              ),
                            ],
                          )
                        : orders.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 65),
                              Center(
                                child: Container(
                                  height: 88,
                                  width: 88,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _search.isNotEmpty || _filter != 'all'
                                        ? Icons.search_off_rounded
                                        : Icons.receipt_long_rounded,
                                    size: 39,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: Text(
                                  _search.isNotEmpty || _filter != 'all'
                                      ? 'No matching orders'
                                      : 'No orders yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 36,
                                ),
                                child: Text(
                                  _search.isNotEmpty || _filter != 'all'
                                      ? 'Try another search or select a different filter.'
                                      : 'New orders will appear here once they are created.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (_search.isNotEmpty || _filter != 'all')
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Center(
                                    child: OutlinedButton.icon(
                                      onPressed: () => setState(() {
                                        _search = '';
                                        _filter = 'all';
                                      }),
                                      icon: const Icon(Icons.filter_alt_off),
                                      label: const Text('Clear filters'),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 2,
                                  right: 2,
                                  bottom: 12,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Order list',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...orders.asMap().entries.map(
                                (entry) => TweenAnimationBuilder<double>(
                                  key: ValueKey(entry.value.id),
                                  tween: Tween(begin: 0, end: 1),
                                  duration: Duration(
                                    milliseconds: 250 + (entry.key % 5) * 55,
                                  ),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    return Opacity(
                                      opacity: value,
                                      child: Transform.translate(
                                        offset: Offset(0, 12 * (1 - value)),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: OrderTile(
                                    order: entry.value,
                                    customerName: _customerName(
                                      entry.value.customerId,
                                    ),
                                    onTap: () => context
                                        .push('/orders/${entry.value.id}')
                                        .then((_) => _load()),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/orders/new').then((_) => _load()),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Order'),
            )
          : null,
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
