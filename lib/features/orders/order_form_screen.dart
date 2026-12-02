import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/order_api.dart';
import '../../core/api/customer_api.dart';
import '../../core/api/product_api.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';

class _Line {
  int? productId;
  double quantity = 1;
  double unitPrice = 0;
  double get subtotal => quantity * unitPrice;
}

class OrderFormScreen extends ConsumerStatefulWidget {
  const OrderFormScreen({super.key});
  @override
  ConsumerState<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends ConsumerState<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Customer> _customers = [];
  List<dynamic> _products = [];
  final List<_Line> _items = [_Line()];

  int? _customerId;
  DateTime _orderDate = DateTime.now();
  DateTime? _deliveryDate;
  final _addressCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _addressCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        customerApi.list(),
        productApi.list(),
      ]);
      _customers = results[0] as List<Customer>;
      _products = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  double get _total => _items.fold(0.0, (s, l) => s + l.subtotal);

  Future<void> _pickDeliveryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? DateTime.now().add(const Duration(days: 3)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deliveryDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_customerId == null) {
      setState(() => _error = 'Please select a customer');
      return;
    }
    final validItems = _items
        .where((l) => l.productId != null && l.quantity > 0)
        .toList();
    if (validItems.isEmpty) {
      setState(() => _error = 'Add at least one item');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final order = await orderApi.create(
        customerId: _customerId!,
        orderDate: _orderDate,
        deliveryDate: _deliveryDate,
        deliveryAddress: _addressCtl.text.trim(),
        items: validItems
            .map(
              (l) => {
                'productId': l.productId,
                'quantity': l.quantity,
                'unitPrice': l.unitPrice,
              },
            )
            .toList(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #${order.id} created · ${tzs(order.totalAmount)}',
            ),
          ),
        );
        context.go('/orders/${order.id}');
      }
    } catch (e) {
      setState(() => _error = ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _pickProduct(int i) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: _products.length,
        itemBuilder: (_, idx) {
          final p = _products[idx];
          return ListTile(
            title: Text(p['name'] as String),
            subtitle: Text(tzs((p['unitPrice'] as num).toDouble())),
            onTap: () => Navigator.of(ctx).pop(p['id'] as int),
          );
        },
      ),
    );
    if (selected != null) {
      final p = _products.firstWhere((p) => p['id'] == selected);
      setState(() {
        _items[i].productId = selected;
        _items[i].unitPrice = (p['unitPrice'] as num).toDouble();
      });
    }
  }

  String _productName(int? id) {
    if (id == null) return 'Select product';
    try {
      return _products.firstWhere((p) => p['id'] == id)['name'] as String;
    } catch (_) {
      return '#$id';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('New Order')),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _customerId,
              decoration: const InputDecoration(
                labelText: 'Customer *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: _customers
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        '${c.name}${c.phone != null ? ' · ${c.phone}' : ''}',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _customerId = v),
              validator: (v) => v == null ? 'Select a customer' : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Order date'),
              subtitle: Text(dateFmt(_orderDate)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _orderDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (picked != null) setState(() => _orderDate = picked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.local_shipping),
              title: const Text('Delivery date'),
              subtitle: Text(
                _deliveryDate == null ? 'Not set' : dateFmt(_deliveryDate),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: _pickDeliveryDate,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _addressCtl,
              decoration: const InputDecoration(
                labelText: 'Delivery address',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Items',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                  onPressed: () => setState(() => _items.add(_Line())),
                ),
              ],
            ),
            ..._items.asMap().entries.map((entry) {
              final i = entry.key;
              final line = entry.value;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _productName(line.productId),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          line.productId == null
                              ? 'Tap to choose product'
                              : tzs(line.unitPrice),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => setState(() => _items.removeAt(i)),
                        ),
                        onTap: () => _pickProduct(i),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: line.quantity.toStringAsFixed(0),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Quantity',
                              ),
                              onChanged: (v) {
                                line.quantity = double.tryParse(v) ?? 0;
                                setState(() {});
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              initialValue: line.unitPrice.toStringAsFixed(0),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Unit price',
                              ),
                              onChanged: (v) {
                                line.unitPrice = double.tryParse(v) ?? 0;
                                setState(() {});
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Subtotal: ${tzs(line.subtotal)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(
                    'Total',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    tzs(_total),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Create Order'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
