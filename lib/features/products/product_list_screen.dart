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
    if (mounted) setState(() => _loading = true);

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
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        existing == null
                            ? Icons.add_box_outlined
                            : Icons.edit_outlined,
                        color: Theme.of(ctx).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            existing == null ? 'New product' : 'Edit product',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Enter the product details below',
                            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameCtl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Product name *',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<int>(
                  initialValue: unitId,
                  decoration: const InputDecoration(
                    labelText: 'Measurement unit *',
                    prefixIcon: Icon(Icons.straighten_rounded),
                  ),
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
                const SizedBox(height: 15),
                TextField(
                  controller: priceCtl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Unit price (TZS) *',
                    prefixIcon: Icon(Icons.payments_outlined),
                    helperText: 'Enter the selling price per unit',
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    secondary: Icon(
                      Icons.toggle_on_outlined,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                    title: const Text(
                      'Product active',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      active ? 'Available for use' : 'Currently inactive',
                    ),
                    value: active,
                    onChanged: (v) => setSheetState(() => active = v),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtl.text.trim().isEmpty || unitId == null) {
                            setSheetState(
                              () => error = 'Name and unit required',
                            );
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

                            if (ctx.mounted) {
                              Navigator.of(ctx).pop(true);
                            }
                          } catch (e) {
                            setSheetState(() {
                              error = ApiClient.errorMessage(e);
                              saving = false;
                            });
                          }
                        },
                  icon: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          existing == null
                              ? Icons.add_rounded
                              : Icons.save_outlined,
                        ),
                  label: Text(
                    saving
                        ? 'Saving...'
                        : existing == null
                        ? 'Create product'
                        : 'Save changes',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    nameCtl.dispose();
    priceCtl.dispose();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canCreate = auth.can(Permission.productCreate);
    final canUpdate = auth.can(Permission.productUpdate);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final products = _filtered;
    final activeCount = _products.where((p) => p['active'] ?? true).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            tooltip: 'Refresh products',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 47,
                        width: 47,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.inventory_2_rounded,
                          color: colors.primary,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Product catalogue',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Manage products, units and selling prices.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onPrimaryContainer.withValues(
                                  alpha: 0.78,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _ProductSummary(
                        icon: Icons.inventory_2_outlined,
                        label: 'Total products',
                        value: '${_products.length}',
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProductSummary(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Active products',
                        value: '$activeCount',
                        color: colors.tertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                TextField(
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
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
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: products.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 65),
                              Center(
                                child: Container(
                                  height: 86,
                                  width: 86,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _search.isNotEmpty
                                        ? Icons.search_off_rounded
                                        : Icons.inventory_2_outlined,
                                    size: 38,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: Text(
                                  _search.isNotEmpty
                                      ? 'No matching products'
                                      : 'No products yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Center(
                                child: Text(
                                  _search.isNotEmpty
                                      ? 'Try another product name.'
                                      : 'Your products will appear here.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (_search.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 15),
                                  child: Center(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          setState(() => _search = ''),
                                      icon: const Icon(Icons.close_rounded),
                                      label: const Text('Clear search'),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                            itemCount: products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final p = products[i];
                              final isActive = p['active'] ?? true;

                              return TweenAnimationBuilder<double>(
                                key: ValueKey(p['id']),
                                tween: Tween(begin: 0, end: 1),
                                duration: Duration(
                                  milliseconds: 250 + (i % 5) * 50,
                                ),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, 10 * (1 - value)),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Card(
                                  elevation: 0,
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: canUpdate
                                        ? () => _openForm(p)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Container(
                                            height: 49,
                                            width: 49,
                                            decoration: BoxDecoration(
                                              color: isActive
                                                  ? colors.primaryContainer
                                                  : colors
                                                        .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                            child: Icon(
                                              Icons.category_rounded,
                                              color: isActive
                                                  ? colors.primary
                                                  : colors.onSurfaceVariant,
                                              size: 24,
                                            ),
                                          ),
                                          const SizedBox(width: 13),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  p['name'] as String,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  'Unit: ${_unitName(p['unitId'] as int)}',
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                                const SizedBox(height: 7),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: isActive
                                                        ? colors
                                                              .primaryContainer
                                                        : colors
                                                              .surfaceContainerHighest,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    isActive
                                                        ? 'ACTIVE'
                                                        : 'INACTIVE',
                                                    style: theme
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color: isActive
                                                              ? colors.primary
                                                              : colors
                                                                    .onSurfaceVariant,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: 0.5,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                tzs(
                                                  (p['unitPrice'] as num)
                                                      .toDouble(),
                                                ),
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: colors.primary,
                                                    ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                'Per unit',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: colors
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                              if (canUpdate) ...[
                                                const SizedBox(height: 7),
                                                Icon(
                                                  Icons.edit_outlined,
                                                  size: 16,
                                                  color:
                                                      colors.onSurfaceVariant,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Product'),
            )
          : null,
    );
  }
}

class _ProductSummary extends StatelessWidget {
  const _ProductSummary({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
