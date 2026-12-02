import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/production_batch_api.dart';
import '../../core/api/master_data_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/utils/formatters.dart';

class ProductionBatchListScreen extends ConsumerStatefulWidget {
  const ProductionBatchListScreen({super.key});
  @override
  ConsumerState<ProductionBatchListScreen> createState() =>
      _ProductionBatchListScreenState();
}

class _ProductionBatchListScreenState
    extends ConsumerState<ProductionBatchListScreen> {
  bool _loading = true;
  List<dynamic> _batches = [];
  List<dynamic> _products = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        productionBatchApi.list(),
        productsApi.list(),
      ]);
      _batches = results[0];
      _products = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _productName(int id) {
    try {
      return _products.firstWhere((p) => p['id'] == id)['name'];
    } catch (_) {
      return '#$id';
    }
  }

  Future<void> _openForm() async {
    int? productId;
    final qtyCtl = TextEditingController(text: '0');
    final wasteCtl = TextEditingController(text: '0');
    final costCtl = TextEditingController(text: '0');
    final wasteReasonCtl = TextEditingController();
    DateTime producedOn = DateTime.now();
    bool saving = false;
    String? error;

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'New Production Batch',
                  style: Theme.of(ctx).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: productId,
                  decoration: const InputDecoration(labelText: 'Product *'),
                  items: _products
                      .map<DropdownMenuItem<int>>(
                        (p) => DropdownMenuItem(
                          value: p['id'] as int,
                          child: Text(p['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSheetState(() => productId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity produced *',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: wasteCtl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Wastage qty'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: wasteReasonCtl,
                  decoration: const InputDecoration(
                    labelText: 'Wastage reason',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costCtl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Production cost (TZS)',
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: const Text('Produced on'),
                  subtitle: Text(dateFmt(producedOn)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: producedOn,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null)
                      setSheetState(() => producedOn = picked);
                  },
                ),
                if (error != null) ...[
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (productId == null) {
                            setSheetState(() => error = 'Select a product');
                            return;
                          }
                          setSheetState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await productionBatchApi.create(
                              productId: productId!,
                              quantityProduced:
                                  double.tryParse(qtyCtl.text) ?? 0,
                              wastageQty: double.tryParse(wasteCtl.text) ?? 0,
                              wastageReason: wasteReasonCtl.text.trim(),
                              productionCost: double.tryParse(costCtl.text),
                              producedOn: producedOn,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setSheetState(() {
                              error = ApiClient.errorMessage(e);
                              saving = false;
                            });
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
                      : const Text('Create'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Production Batches')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _batches.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No batches yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _batches.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final b = _batches[i];
                        final date = b['producedOn'] != null
                            ? DateTime.tryParse(b['producedOn'])
                            : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              Icons.precision_manufacturing,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            _productName(b['productId'] as int),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Produced: ${b['quantityProduced']} · Wastage: ${b['wastageQty']} · ${dateFmt(date)}',
                          ),
                          trailing: b['productionCost'] != null
                              ? Text(
                                  tzs((b['productionCost'] as num).toDouble()),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
            ),
      floatingActionButton: auth.can(Permission.productionCreate)
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('New Batch'),
            )
          : null,
    );
  }
}
