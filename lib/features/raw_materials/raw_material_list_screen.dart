import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/raw_material_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';

class RawMaterialListScreen extends ConsumerStatefulWidget {
  const RawMaterialListScreen({super.key});

  @override
  ConsumerState<RawMaterialListScreen> createState() =>
      _RawMaterialListScreenState();
}

class _RawMaterialListScreenState extends ConsumerState<RawMaterialListScreen> {
  bool _loading = true;
  String? _error;
  List<RawMaterial> _materials = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final materials = await rawMaterialApi.list();
      if (!mounted) return;

      setState(() {
        _materials = materials;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to load stock. Check your connection and try again.';
      });
    }
  }

  List<RawMaterial> get _filtered {
    if (_search.isEmpty) return _materials;

    final query = _search.toLowerCase();

    return _materials
        .where((material) => material.name.toLowerCase().contains(query))
        .toList();
  }

  String _quantity(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  Future<void> _openMovementSheet(RawMaterial material) async {
    String type = 'IN';
    final qtyCtl = TextEditingController(text: '1');
    final reasonCtl = TextEditingController();

    bool saving = false;
    String? error;

    try {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final colors = theme.colorScheme;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.inventory_2_rounded,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Adjust stock',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                material.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warehouse_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Current stock',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            _quantity(material.currentStock),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Movement type',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 9),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'IN',
                          label: Text('Stock IN'),
                          icon: Icon(Icons.add_rounded),
                        ),
                        ButtonSegment(
                          value: 'OUT',
                          label: Text('Stock OUT'),
                          icon: Icon(Icons.remove_rounded),
                        ),
                      ],
                      selected: {type},
                      onSelectionChanged: (selection) {
                        setSheetState(() => type = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: qtyCtl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: reasonCtl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Reason (optional)',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          error!,
                          style: TextStyle(color: colors.onErrorContainer),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final quantity =
                                  double.tryParse(qtyCtl.text.trim()) ?? 0;

                              if (quantity <= 0) {
                                setSheetState(() {
                                  error = 'Enter a quantity greater than zero.';
                                });
                                return;
                              }

                              setSheetState(() {
                                saving = true;
                                error = null;
                              });

                              try {
                                await rawMaterialApi.recordMovement(
                                  rawMaterialId: material.id,
                                  type: type,
                                  quantity: quantity,
                                  reason: reasonCtl.text.trim(),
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
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(saving ? 'Recording...' : 'Record movement'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } finally {
      qtyCtl.dispose();
      reasonCtl.dispose();
    }

    if (mounted) await _load();
  }

  Widget _summaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _materialCard(RawMaterial material, bool canAdjust) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lowStock = material.lowStock;
    final statusColor = lowStock ? colors.error : colors.primary;
    final maximum = (material.reorderLevel * 2)
        .clamp(1.0, double.infinity)
        .toDouble();
    final stockRatio = (material.currentStock / maximum)
        .clamp(0.0, 1.0)
        .toDouble();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canAdjust ? () => _openMovementSheet(material) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: lowStock
                          ? colors.errorContainer
                          : colors.primaryContainer,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      lowStock
                          ? Icons.inventory_rounded
                          : Icons.inventory_2_rounded,
                      color: lowStock
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              lowStock
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_rounded,
                              size: 14,
                              color: statusColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              lowStock ? 'Needs restocking' : 'Stock healthy',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (canAdjust)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: colors.primary,
                        size: 19,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AVAILABLE STOCK',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _quantity(material.currentStock),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: lowStock ? colors.error : colors.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'REORDER LEVEL',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _quantity(material.reorderLevel),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: stockRatio,
                  minHeight: 7,
                  backgroundColor: colors.surfaceContainerHighest,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      lowStock
                          ? 'Below the recommended stock level'
                          : 'Sufficient stock available',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (canAdjust) ...[
                    Text(
                      'Adjust stock',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: colors.primary,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canAdjust = auth.can(Permission.stockRecord);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final lowStockCount = _materials.where((m) => m.lowStock).length;
    final healthyCount = _materials.length - lowStockCount;
    final materials = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raw Materials'),
        actions: [
          IconButton(
            tooltip: 'Refresh stock',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.primary,
                  Color.lerp(colors.primary, colors.tertiary, 0.35)!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'INVENTORY CONTROL',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Know what you have.',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Monitor material levels and keep production moving.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: const Icon(
                        Icons.warehouse_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    _summaryCard(
                      label: 'Materials',
                      value: '${_materials.length}',
                      icon: Icons.inventory_2_rounded,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 9),
                    _summaryCard(
                      label: 'Low stock',
                      value: '$lowStockCount',
                      icon: Icons.warning_amber_rounded,
                      color: Colors.orange.shade300,
                    ),
                    const SizedBox(width: 9),
                    _summaryCard(
                      label: 'Healthy',
                      value: '$healthyCount',
                      icon: Icons.check_circle_rounded,
                      color: Colors.lightGreenAccent.shade100,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 13),
            child: TextField(
              onChanged: (value) => setState(() => _search = value.trim()),
              decoration: InputDecoration(
                hintText: 'Search raw materials',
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
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _error != null
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(28),
                            children: [
                              const SizedBox(height: 65),
                              Icon(
                                Icons.cloud_off_rounded,
                                size: 48,
                                color: colors.error,
                              ),
                              const SizedBox(height: 15),
                              Center(
                                child: Text(
                                  'Could not load stock',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: FilledButton.icon(
                                  onPressed: _load,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Try again'),
                                ),
                              ),
                            ],
                          )
                        : materials.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(28),
                            children: [
                              const SizedBox(height: 65),
                              Icon(
                                _search.isEmpty
                                    ? Icons.inventory_2_outlined
                                    : Icons.search_off_rounded,
                                size: 52,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 15),
                              Center(
                                child: Text(
                                  _search.isEmpty
                                      ? 'No raw materials yet'
                                      : 'No matching materials',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Center(
                                child: Text(
                                  _search.isEmpty
                                      ? 'Your materials will appear here when added.'
                                      : 'Try searching with another material name.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 5, 16, 30),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 2,
                                  right: 2,
                                  bottom: 13,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Your materials',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${materials.length} items',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              ...materials.map(
                                (material) =>
                                    _materialCard(material, canAdjust),
                              ),
                            ],
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
