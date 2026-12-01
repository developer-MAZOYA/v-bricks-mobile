import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/order_api.dart';
import '../../core/api/customer_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});
  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen> {
  bool _loading = true;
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
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        orderApi.list(),
        customerApi.list(),
      ]);
      _orders = results[0] as List<Order>;
      _customers = results[1] as List<Customer>;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _customerName(int id) =>
      _customers.firstWhere((c) => c.id == id, orElse: () => Customer(id: id, name: '#$id')).name;

  List<Order> get _filtered {
    var list = _orders;
    if (_filter != 'all') {
      if (_filter == 'unpaid') {
        list = list.where((o) => o.status != OrderStatus.paid && o.status != OrderStatus.cancelled).toList();
      } else {
        list = list.where((o) => orderStatusWire(o.status) == _filter).toList();
      }
    }
    if (_search.isNotEmpty) {
      final s = _search.toLowerCase();
      list = list.where((o) =>
          o.id.toString().contains(s) ||
          _customerName(o.customerId).toLowerCase().contains(s)).toList();
    }
    return list;
  }

  Color _statusColor(OrderStatus s) {
    final cs = Theme.of(context).colorScheme;
    switch (s) {
      case OrderStatus.pending: return cs.tertiary;
      case OrderStatus.inProduction: return cs.primary;
      case OrderStatus.ready: return cs.secondary;
      case OrderStatus.delivered: return const Color(0xFF16A34A);
      case OrderStatus.paid: return const Color(0xFF16A34A);
      case OrderStatus.cancelled: return cs.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canCreate = auth.can(Permission.orderCreate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by # or customer',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 8),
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
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _filtered.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 100),
                        Center(
                          child: Column(
                            children: [
                              const Text('📋', style: TextStyle(fontSize: 48)),
                              const SizedBox(height: 8),
                              Text('No orders', style: Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final o = _filtered[i];
                        final color = _statusColor(o.status);
                        return ListTile(
                          onTap: () => context.push('/orders/${o.id}').then((_) => _load()),
                          title: Row(
                            children: [
                              Text('#${o.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_customerName(o.customerId),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(dateShort(o.orderDate)),
                              if (o.balance > 0)
                                Text('Balance: ${tzs(o.balance)}',
                                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(tzs(o.totalAmount),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(orderStatusLabel(o.status),
                                    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/orders/new').then((_) => _load()),
              icon: const Icon(Icons.add),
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
