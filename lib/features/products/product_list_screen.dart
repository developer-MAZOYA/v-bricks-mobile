import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/master_data_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/utils/formatters.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});
  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  bool _loading = true;
  List<dynamic> _products = [];
  List<dynamic> _units = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([productsApi.list(), unitsApi.list()]);
      _products = results[0];
      _units = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _unitName(int id) {
    try {
      return _units.firstWhere((u) => u['id'] == id)['name'];
    } catch (_) {
      return '#$id';
    }
  }

  List<dynamic> get _filtered => _search.isEmpty
      ? _products
      : _products
            .where(
              (p) => (p['name'] as String).toLowerCase().contains(
                _search.toLowerCase(),
              ),
            )
            .toList();

  Future<void> _openForm([Map<String, dynamic>? existing]) async {
    final nameCtl = TextEditingController(text: existing?['name'] ?? '');
    final priceCtl = TextEditingController(
      text: existing != null
          ? (existing['unitPrice'] as num).toStringAsFixed(0)
          : '0',
    );
    int? unitId = existing?['unitId'];
    bool active = existing?['active'] ?? true;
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'New Product' : 'Edit Product',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtl,
                decoration: const InputDecoration(labelText: 'Name *'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: unitId,
                decoration: const InputDecoration(labelText: 'Unit *'),
                items: _units
                    .map<DropdownMenuItem<int>>(
                      (u) => DropdownMenuItem(
                        value: u['id'] as int,
                        child: Text(u['name'] as String),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setSheetState(() => unitId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Unit price (TZS) *',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: active,
                onChanged: (v) => setSheetState(() => active = v),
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
                        if (nameCtl.text.trim().isEmpty || unitId == null) {
                          setSheetState(() => error = 'Name and unit required');
                          return;
                        }
                        setSheetState(() {
                          saving = true;
                          error = null;
                        });
                        try {
                          final body = {
                            'name': nameCtl.text.trim(),
                            'unitId': unitId,
                            'unitPrice': double.tryParse(priceCtl.text) ?? 0,
                            'active': active,
                          };
                          if (existing == null) {
                            await productsApi.create(body);
                          } else {
                            await productsApi.update(
                              existing['id'] as int,
                              body,
                            );
                          }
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
                    : Text(existing == null ? 'Create' : 'Save'),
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
    final canCreate = auth.can(Permission.productCreate);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search products',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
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
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No products yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final p = _filtered[i];
                        final active = p['active'] ?? true;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: active
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                            child: Icon(
                              Icons.category_outlined,
                              color: active
                                  ? Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                          ),
                          title: Text(
                            p['name'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Unit: ${_unitName(p['unitId'] as int)}'
                            '${!active ? ' · Inactive' : ''}',
                          ),
                          trailing: Text(
                            tzs((p['unitPrice'] as num).toDouble()),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onTap: auth.can(Permission.productUpdate)
                              ? () => _openForm(p)
                              : null,
                        );
                      },
                    ),
            ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('New Product'),
            )
          : null,
    );
  }
}
