import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/order_api.dart';
import '../../core/api/customer_api.dart';
import '../../core/api/payment_api.dart';
import '../../core/api/product_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../core/native/share_service.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});
  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _loading = true;
  Order? _order;
  List<OrderItem> _items = [];
  List<Payment> _payments = [];
  List<dynamic> _products = [];
  Customer? _customer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final order = await orderApi.get(widget.orderId);
      final items = await orderApi.items(widget.orderId);
      final payments = await paymentApi.byOrder(widget.orderId);
      final products = await productApi.list();
      final customers = await customerApi.list();
      _order = order;
      _items = items;
      _payments = payments;
      _products = products;
      try {
        _customer = customers.firstWhere((c) => c.id == order.customerId);
      } catch (_) {}
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _productName(int id) {
    try {
      final p = _products.firstWhere((p) => p['id'] == id);
      return p['name'] as String;
    } catch (_) {
      return '#$id';
    }
  }

  Color _statusColor(OrderStatus s) {
    final cs = Theme.of(context).colorScheme;
    switch (s) {
      case OrderStatus.pending:
        return cs.tertiary;
      case OrderStatus.inProduction:
        return cs.primary;
      case OrderStatus.ready:
        return cs.secondary;
      case OrderStatus.delivered:
        return const Color(0xFF16A34A);
      case OrderStatus.paid:
        return const Color(0xFF16A34A);
      case OrderStatus.cancelled:
        return cs.error;
    }
  }

  Future<void> _openPaymentSheet() async {
    final amountCtl = TextEditingController(
      text: _order!.balance.toStringAsFixed(0),
    );
    String method = 'CASH';
    DateTime paidOn = DateTime.now();
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Record Payment',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Outstanding: ${tzs(_order!.balance)}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount (TZS)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Method'),
                items: const [
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(
                    value: 'MOBILE_MONEY',
                    child: Text('Mobile Money'),
                  ),
                  DropdownMenuItem(value: 'BANK', child: Text('Bank')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                ],
                onChanged: (v) => setSheetState(() => method = v!),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: const Text('Paid on'),
                subtitle: Text(dateFmt(paidOn)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: paidOn,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) setSheetState(() => paidOn = picked);
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final amount =
                            double.tryParse(amountCtl.text.trim()) ?? 0;
                        if (amount <= 0) return;
                        setSheetState(() => saving = true);
                        try {
                          await paymentApi.record(
                            orderId: _order!.id,
                            amount: amount,
                            method: method,
                            paidOn: paidOn,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(ApiClient.errorMessage(e)),
                              ),
                            );
                          }
                        } finally {
                          setSheetState(() => saving = false);
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Record Payment'),
              ),
            ],
          ),
        ),
      ),
    );

    await _load();
  }


  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final o = _order;

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${widget.orderId}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share receipt',
            onPressed: () {
              if (_order == null) return;
              final names = <int, String>{};
              for (final p in _products) {
                names[p['id'] as int] = p['name'] as String;
              }
              ShareService.shareOrderReceipt(
                order: _order!,
                customerName: _customer?.name ?? 'Customer',
                items: _items,
                productNames: names,
              );
            },
          ),
        ],
      ),
      body: _loading || o == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: KpiCard(
                            label: 'Total',
                            value: tzs(o.totalAmount),
                            tone: KpiTone.blue,
                            icon: Icons.receipt_long,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: KpiCard(
                            label: 'Balance',
                            value: tzs(o.balance),
                            tone: o.balance > 0 ? KpiTone.red : KpiTone.green,
                            icon: Icons.account_balance_wallet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(o.status)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            orderStatusLabel(o.status),
                            style: TextStyle(
                              color: _statusColor(o.status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Customer
                  if (_customer != null)
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(_customer!.name),
                      subtitle: Text(
                        [
                          if (_customer!.phone != null) _customer!.phone!,
                          if (_customer!.location != null) _customer!.location!,
                        ].join(' · '),
                      ),
                    ),

                  // Dates
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Ordered'),
                    subtitle: Text(dateFmt(o.orderDate)),
                  ),
                  if (o.deliveryDate != null)
                    ListTile(
                      leading: const Icon(Icons.local_shipping),
                      title: const Text('Delivery'),
                      subtitle: Text(dateFmt(o.deliveryDate)),
                    ),
                  if (o.deliveryAddress != null &&
                      o.deliveryAddress!.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.location_on),
                      title: const Text('Delivery address'),
                      subtitle: Text(o.deliveryAddress!),
                    ),

                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Text(
                      'Items',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ..._items.map(
                    (i) => ListTile(
                      title: Text(_productName(i.productId)),
                      subtitle: Text('${i.quantity} × ${tzs(i.unitPrice)}'),
                      trailing: Text(
                        tzs(i.subtotal),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No items',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),

                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Payments',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (o.balance > 0 && auth.can(Permission.paymentRecord))
                          TextButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text('Record'),
                            onPressed: _openPaymentSheet,
                          ),
                      ],
                    ),
                  ),
                  ..._payments.map(
                    (p) => ListTile(
                      leading: const Icon(Icons.receipt),
                      title: Text(tzs(p.amount)),
                      subtitle: Text(
                        '${p.method ?? '—'} · ${dateFmt(p.paidOn)}',
                      ),
                    ),
                  ),
                  if (_payments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No payments yet',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
    );
  }
}
