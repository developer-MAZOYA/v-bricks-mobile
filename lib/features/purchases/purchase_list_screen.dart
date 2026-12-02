import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/purchase_api.dart';
import '../../core/api/master_data_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/utils/formatters.dart';

class PurchaseListScreen extends ConsumerStatefulWidget {
  const PurchaseListScreen({super.key});
  @override
  ConsumerState<PurchaseListScreen> createState() => _PurchaseListScreenState();
}

class _PurchaseListScreenState extends ConsumerState<PurchaseListScreen> {
  bool _loading = true;
  List<dynamic> _purchases = [];
  List<dynamic> _suppliers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        purchaseApi.list(),
        suppliersApi.list(),
      ]);
      _purchases = results[0];
      _suppliers = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _supplierName(int id) {
    try {
      return _suppliers.firstWhere((s) => s['id'] == id)['name'];
    } catch (_) {
      return '#$id';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canCreate = auth.can(Permission.purchaseCreate);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchases')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _purchases.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No purchases yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _purchases.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final p = _purchases[i];
                        final date = p['purchaseDate'] != null
                            ? DateTime.tryParse(p['purchaseDate'])
                            : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              Icons.shopping_cart_outlined,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            '#${p['id']} · ${_supplierName(p['supplierId'] as int)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(dateFmt(date)),
                          trailing: Text(
                            tzs((p['totalAmount'] as num).toDouble()),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.push('/purchases/new').then((_) => _load()),
              icon: const Icon(Icons.add),
              label: const Text('New Purchase'),
            )
          : null,
    );
  }
}
