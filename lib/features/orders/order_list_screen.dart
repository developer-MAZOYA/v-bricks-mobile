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
      final results = await Future.wait([orderApi.list(), customerApi.list()]);

      if (!mounted) return;

      setState(() {
        _orders = results[0] as List<Order>;
        _customers = results[1] as List<Customer>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to load orders. Check your connection and try again.';
      });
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
                TextField(
                  onChanged: (value) => setState(() => _search = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search by order number or customer',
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
                const SizedBox(height: 14),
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
                                size: 46,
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
                              const SizedBox(height: 90),
                              Icon(
                                _search.isNotEmpty || _filter != 'all'
                                    ? Icons.search_off_rounded
                                    : Icons.receipt_long_rounded,
                                size: 48,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 14),
                              Center(
                                child: Text(
                                  _search.isNotEmpty || _filter != 'all'
                                      ? 'No matching orders'
                                      : 'No orders yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Center(
                                child: Text(
                                  _search.isNotEmpty || _filter != 'all'
                                      ? 'Try changing your search or filter.'
                                      : 'New orders will appear here.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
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
                                    Text(
                                      '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              ...orders.map(
                                (order) => OrderTile(
                                  order: order,
                                  customerName: _customerName(order.customerId),
                                  onTap: () => context
                                      .push('/orders/${order.id}')
                                      .then((_) => _load()),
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
