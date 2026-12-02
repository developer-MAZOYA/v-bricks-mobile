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
  final TextEditingController _searchController = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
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

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _quantity(dynamic value) {
    final number = _number(value);
    return number == number.truncateToDouble()
        ? number.toStringAsFixed(0)
        : number.toStringAsFixed(2);
  }

  List<dynamic> get _filteredBatches {
    if (_search.trim().isEmpty) return _batches;

    final query = _search.toLowerCase().trim();
    return _batches.where((batch) {
      final productId = batch['productId'] as int?;
      final product = productId == null ? '' : _productName(productId);
      final date = batch['producedOn']?.toString() ?? '';
      return product.toLowerCase().contains(query) ||
          date.toLowerCase().contains(query) ||
          _quantity(batch['quantityProduced']).contains(query);
    }).toList();
  }

  double get _totalProduced => _batches.fold<double>(
    0,
    (total, batch) => total + _number(batch['quantityProduced']),
  );

  double get _totalWastage => _batches.fold<double>(
    0,
    (total, batch) => total + _number(batch['wastageQty']),
  );

  Future<void> _openForm() async {
    int? productId;
    final qtyCtl = TextEditingController(text: '0');
    final wasteCtl = TextEditingController(text: '0');
    final costCtl = TextEditingController(text: '0');
    final wasteReasonCtl = TextEditingController();
    DateTime producedOn = DateTime.now();
    bool saving = false;
    String? error;

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final colors = Theme.of(ctx).colorScheme;

            InputDecoration inputDecoration(
              String label,
              IconData icon, {
              String? hint,
            }) {
              return InputDecoration(
                labelText: label,
                hintText: hint,
                prefixIcon: Icon(icon, size: 20),
                filled: true,
                fillColor: colors.surfaceContainerHighest.withValues(
                  alpha: 0.45,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: colors.primary, width: 1.5),
                ),
              );
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.92,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    MediaQuery.of(ctx).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.outlineVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              Icons.precision_manufacturing_rounded,
                              color: colors.onPrimaryContainer,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'New production batch',
                                  style: Theme.of(ctx).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Record your finished production',
                                  style: Theme.of(ctx).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),
                      _formSectionTitle(ctx, 'PRODUCT DETAILS'),
                      const SizedBox(height: 11),
                      DropdownButtonFormField<int>(
                        initialValue: productId,
                        isExpanded: true,
                        decoration: inputDecoration(
                          'Select product *',
                          Icons.inventory_2_outlined,
                        ),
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
                      const SizedBox(height: 23),
                      _formSectionTitle(ctx, 'PRODUCTION OUTPUT'),
                      const SizedBox(height: 11),
                      TextField(
                        controller: qtyCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Quantity produced *',
                          Icons.inventory_outlined,
                          hint: 'Enter finished quantity',
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: wasteCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Wastage quantity',
                          Icons.delete_outline_rounded,
                          hint: 'Enter wastage quantity',
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: wasteReasonCtl,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: inputDecoration(
                          'Wastage reason',
                          Icons.notes_rounded,
                          hint: 'Optional explanation',
                        ),
                      ),
                      const SizedBox(height: 23),
                      _formSectionTitle(ctx, 'COST & DATE'),
                      const SizedBox(height: 11),
                      TextField(
                        controller: costCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Production cost (TZS)',
                          Icons.payments_outlined,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Material(
                        color: colors.surfaceContainerHighest.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: producedOn,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                            );
                            if (picked != null) {
                              setSheetState(() => producedOn = picked);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_month_rounded,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Production date',
                                        style: Theme.of(ctx)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        dateFmt(producedOn),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: colors.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: colors.onErrorContainer,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  error!,
                                  style: TextStyle(
                                    color: colors.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: saving
                              ? null
                              : () async {
                                  if (productId == null) {
                                    setSheetState(
                                      () => error = 'Select a product',
                                    );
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
                                      wastageQty:
                                          double.tryParse(wasteCtl.text) ?? 0,
                                      wastageReason: wasteReasonCtl.text.trim(),
                                      productionCost: double.tryParse(
                                        costCtl.text,
                                      ),
                                      producedOn: producedOn,
                                    );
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
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline_rounded),
                          label: Text(
                            saving
                                ? 'Saving batch...'
                                : 'Create production batch',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    } finally {
      qtyCtl.dispose();
      wasteCtl.dispose();
      costCtl.dispose();
      wasteReasonCtl.dispose();
    }

    if (mounted) await _load();
  }

  Widget _formSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _statCard({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _batchCard(BuildContext context, dynamic batch, int index) {
    final colors = Theme.of(context).colorScheme;
    final productId = batch['productId'] as int?;
    final product = productId == null
        ? 'Unknown product'
        : _productName(productId);
    final date = batch['producedOn'] != null
        ? DateTime.tryParse(batch['producedOn'].toString())
        : null;
    final produced = batch['quantityProduced'];
    final wastage = batch['wastageQty'];
    final cost = batch['productionCost'];

    return TweenAnimationBuilder<double>(
      key: ValueKey(batch['id'] ?? '$index-$product'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index % 5) * 65),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 15 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.65),
          ),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 47,
                    height: 47,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.precision_manufacturing_rounded,
                      color: colors.onPrimaryContainer,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              dateFmt(date),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (cost != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'PRODUCTION COST',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontSize: 9,
                                letterSpacing: 0.5,
                                color: colors.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tzs(_number(cost)),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: 0.65),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _batchMetric(
                      context,
                      icon: Icons.inventory_2_outlined,
                      label: 'Produced',
                      value: _quantity(produced),
                      color: colors.primary,
                    ),
                  ),
                  Container(width: 1, height: 34, color: colors.outlineVariant),
                  Expanded(
                    child: _batchMetric(
                      context,
                      icon: Icons.delete_outline_rounded,
                      label: 'Wastage',
                      value: _quantity(wastage),
                      color: colors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _batchMetric(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        const SizedBox(width: 3),
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context, {required bool searching}) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 55),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(23),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.65),
                shape: BoxShape.circle,
              ),
              child: Icon(
                searching
                    ? Icons.search_off_rounded
                    : Icons.precision_manufacturing_outlined,
                size: 42,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              searching ? 'No matching batches' : 'No production batches yet',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              searching ? 'Try another product name or search term.' : 'Your production records will appear here once you create your first batch.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final colors = Theme.of(context).colorScheme;
    final batches = _filteredBatches;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Production',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh production',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 105),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.primary,
                          Color.lerp(
                            colors.primary,
                            const Color(0xFF103F32),
                            0.65,
                          )!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -12,
                          top: -15,
                          child: Icon(
                            Icons.factory_rounded,
                            size: 115,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.factory_outlined,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'PRODUCTION OVERVIEW',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Colors.white70,
                                        letterSpacing: 1.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            Text(
                              _quantity(_totalProduced),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Total units produced',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 19),
                            Row(
                              children: [
                                _overviewValue(
                                  context,
                                  '${_batches.length}',
                                  'Batches recorded',
                                ),
                                Container(
                                  height: 30,
                                  width: 1,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 17,
                                  ),
                                  color: Colors.white24,
                                ),
                                _overviewValue(
                                  context,
                                  _quantity(_totalWastage),
                                  'Total wastage',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      _statCard(
                        context: context,
                        label: 'Batches',
                        value: '${_batches.length}',
                        icon: Icons.layers_outlined,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 11),
                      _statCard(
                        context: context,
                        label: 'Wastage',
                        value: _quantity(_totalWastage),
                        icon: Icons.delete_outline_rounded,
                        color: colors.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Production history',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '${batches.length} records',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _search = value),
                    decoration: InputDecoration(
                      hintText: 'Search product or batch...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _search = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                      filled: true,
                      fillColor: colors.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  if (batches.isEmpty)
                    _emptyState(context, searching: _search.isNotEmpty)
                  else
                    ...batches.asMap().entries.map(
                      (entry) => _batchCard(context, entry.value, entry.key),
                    ),
                ],
              ),
            ),
      floatingActionButton: auth.can(Permission.productionCreate)
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'New Batch',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }

  Widget _overviewValue(BuildContext context, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
