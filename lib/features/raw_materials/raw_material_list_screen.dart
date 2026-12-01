import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/raw_material_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';

class RawMaterialListScreen extends ConsumerStatefulWidget {
  const RawMaterialListScreen({super.key});
  @override
  ConsumerState<RawMaterialListScreen> createState() => _RawMaterialListScreenState();
}

class _RawMaterialListScreenState extends ConsumerState<RawMaterialListScreen> {
  bool _loading = true;
  List<RawMaterial> _materials = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _materials = await rawMaterialApi.list();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<RawMaterial> get _filtered => _search.isEmpty
      ? _materials
      : _materials.where((m) => m.name.toLowerCase().contains(_search.toLowerCase())).toList();

  Future<void> _openMovementSheet(RawMaterial m) async {
    String type = 'IN';
    final qtyCtl = TextEditingController(text: '1');
    final reasonCtl = TextEditingController();
    bool saving = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Adjust stock — ${m.name}',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Current: ${m.currentStock}',
                  style: Theme.of(ctx).textTheme.bodySmall),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'IN', label: Text('Stock IN'), icon: Icon(Icons.add)),
                  ButtonSegment(value: 'OUT', label: Text('Stock OUT'), icon: Icon(Icons.remove)),
                ],
                selected: {type},
                onSelectionChanged: (s) => setSheetState(() => type = s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: qtyCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtl,
                decoration: const InputDecoration(labelText: 'Reason (optional)'),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final qty = double.tryParse(qtyCtl.text.trim()) ?? 0;
                        if (qty <= 0) {
                          setSheetState(() => error = 'Quantity must be > 0');
                          return;
                        }
                        setSheetState(() { saving = true; error = null; });
                        try {
                          await rawMaterialApi.recordMovement(
                            rawMaterialId: m.id,
                            type: type,
                            quantity: qty,
                            reason: reasonCtl.text.trim(),
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        } catch (e) {
                          setSheetState(() { error = ApiClient.errorMessage(e); saving = false; });
                        }
                      },
                child: saving
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Record Movement'),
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
    final canAdjust = auth.can(Permission.stockRecord);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raw Materials'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search materials',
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
                  ? ListView(children: const [
                      SizedBox(height: 100),
                      Center(child: Text('No materials')),
                    ])
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final m = _filtered[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: m.lowStock
                                ? Theme.of(context).colorScheme.errorContainer
                                : Theme.of(context).colorScheme.surfaceContainerHighest,
                            child: Icon(
                              m.lowStock ? Icons.warning_amber : Icons.inventory_2,
                              color: m.lowStock ? Theme.of(context).colorScheme.onErrorContainer : null,
                            ),
                          ),
                          title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('Reorder at ${m.reorderLevel}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(m.currentStock.toStringAsFixed(0),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              if (m.lowStock)
                                Text('LOW',
                                    style: TextStyle(color: Theme.of(context).colorScheme.error,
                                        fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          onTap: canAdjust ? () => _openMovementSheet(m) : null,
                        );
                      },
                    ),
            ),
    );
  }
}
