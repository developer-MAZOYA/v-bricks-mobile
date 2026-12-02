import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/purchase_api.dart';
import '../../core/api/master_data_api.dart';
import '../../core/api/raw_material_api.dart';
import '../../core/api/api_client.dart';
import '../../core/utils/formatters.dart';

class _Line {
  int? rawMaterialId;
  double quantity = 1;
  double unitPrice = 0;
  double get subtotal => quantity * unitPrice;
}

class PurchaseFormScreen extends ConsumerStatefulWidget {
  const PurchaseFormScreen({super.key});
  @override
  ConsumerState<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends ConsumerState<PurchaseFormScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<dynamic> _suppliers = [];
  List<dynamic> _materials = [];
  int? _supplierId;
  DateTime _date = DateTime.now();
  List<_Line> _items = [_Line()];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        suppliersApi.list(),
        rawMaterialApi.list(),
      ]);
      _suppliers = results[0];
      _materials = (results[1] as List)
          .map((m) => {'id': m.id, 'name': m.name})
          .toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  double get _total => _items.fold(0.0, (s, l) => s + l.subtotal);

  Future<void> _save() async {
    if (_supplierId == null) {
      setState(() => _error = 'Select a supplier');
      return;
    }
    final valid = _items
        .where((l) => l.rawMaterialId != null && l.quantity > 0)
        .toList();
    if (valid.isEmpty) {
      setState(() => _error = 'Add at least one item');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await purchaseApi.create(
        supplierId: _supplierId!,
        purchaseDate: _date,
        items: valid
            .map(
              (l) => {
                'rawMaterialId': l.rawMaterialId,
                'quantity': l.quantity,
                'unitPrice': l.unitPrice,
              },
            )
            .toList(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase created — stock updated')),
        );
        context.go('/purchases');
      }
    } catch (e) {
      setState(() => _error = ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickMaterial(int i) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: _materials.length,
        itemBuilder: (_, idx) {
          final m = _materials[idx];
          return ListTile(
            title: Text(m['name'] as String),
            onTap: () => Navigator.of(ctx).pop(m['id'] as int),
          );
        },
      ),
    );
    if (selected != null) setState(() => _items[i].rawMaterialId = selected);
  }

  String _materialName(int? id) {
    if (id == null) return 'Select material';
    try {
      return _materials.firstWhere((m) => m['id'] == id)['name'] as String;
    } catch (_) {
      return '#$id';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('New Purchase')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<int>(
            value: _supplierId,
            decoration: const InputDecoration(
              labelText: 'Supplier *',
              prefixIcon: Icon(Icons.business_outlined),
            ),
            items: _suppliers
                .map<DropdownMenuItem<int>>(
                  (s) => DropdownMenuItem(
                    value: s['id'] as int,
                    child: Text(s['name'] as String),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _supplierId = v),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: const Text('Purchase date'),
            subtitle: Text(dateFmt(_date)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (picked != null) setState(() => _date = picked);
            },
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
                        _materialName(line.rawMaterialId),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        line.rawMaterialId == null ? 'Tap to choose' : '',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => setState(() => _items.removeAt(i)),
                      ),
                      onTap: () => _pickMaterial(i),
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
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  tzs(_total),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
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
                : const Text('Create Purchase'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
