import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/raw_material_api.dart';
import '../../core/models/models.dart';
import '../../core/utils/formatters.dart';

class StockMovementListScreen extends ConsumerStatefulWidget {
  const StockMovementListScreen({super.key});
  @override
  ConsumerState<StockMovementListScreen> createState() =>
      _StockMovementListScreenState();
}

class _StockMovementListScreenState
    extends ConsumerState<StockMovementListScreen> {
  bool _loading = true;
  List<StockMovement> _movements = [];
  Map<int, String> _materialNames = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final materials = await rawMaterialApi.list();
      _materialNames = {for (final m in materials) m.id: m.name};
      final all = <StockMovement>[];
      for (final m in materials) {
        final rows = await rawMaterialApi.movements(m.id);
        all.addAll(rows);
      }
      all.sort((a, b) {
        final cmp = (b.movedOn ?? DateTime(1970)).compareTo(
          a.movedOn ?? DateTime(1970),
        );
        return cmp != 0 ? cmp : b.id.compareTo(a.id);
      });
      _movements = all;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stock Movements')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _movements.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No movements yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _movements.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final m = _movements[i];
                        final isIn = m.type == 'IN';
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isIn
                                ? const Color(0xFFDCFCE7)
                                : Theme.of(context).colorScheme.errorContainer,
                            child: Icon(
                              isIn ? Icons.add : Icons.remove,
                              color: isIn
                                  ? const Color(0xFF16A34A)
                                  : Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer,
                            ),
                          ),
                          title: Text(
                            _materialNames[m.rawMaterialId] ??
                                '#${m.rawMaterialId}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${m.reason ?? ''}${m.reason != null ? ' · ' : ''}${dateFmt(m.movedOn)}',
                          ),
                          trailing: Text(
                            '${isIn ? '+' : '-'}${m.quantity.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: isIn
                                  ? const Color(0xFF16A34A)
                                  : Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
