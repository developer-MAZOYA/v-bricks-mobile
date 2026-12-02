import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/raw_material_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';

class StockMovementFormScreen extends ConsumerStatefulWidget {
  const StockMovementFormScreen({super.key});

  @override
  ConsumerState<StockMovementFormScreen> createState() =>
      _StockMovementFormScreenState();
}

class _StockMovementFormScreenState
    extends ConsumerState<StockMovementFormScreen> {
  static const _green = Color(0xFF176B52);
  static const _deepGreen = Color(0xFF104B3B);
  static const _lightGreen = Color(0xFFE3F0E9);
  static const _red = Color(0xFFD94B4B);
  static const _lightRed = Color(0xFFFCEAEA);

  final _quantityController = TextEditingController(text: '1');
  final _reasonController = TextEditingController();

  List<RawMaterial> _materials = [];
  int? _materialId;
  String _type = 'IN';
  DateTime _date = DateTime.now();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  RawMaterial? get _selectedMaterial {
    for (final material in _materials) {
      if (material.id == _materialId) return material;
    }
    return null;
  }

  double get _enteredQuantity =>
      double.tryParse(_quantityController.text.trim()) ?? 0;

  String _formatQuantity(num value) {
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  @override
  void initState() {
    super.initState();
    _load();
    _quantityController.addListener(_refreshPreview);
  }

  @override
  void dispose() {
    _quantityController.removeListener(_refreshPreview);
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final materials = await rawMaterialApi.list();
      if (!mounted) return;

      setState(() {
        _materials = materials;
        _loading = false;
        if (_materialId != null && !materials.any((m) => m.id == _materialId)) {
          _materialId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.errorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final material = _selectedMaterial;
    final quantity = double.tryParse(_quantityController.text.trim()) ?? 0;

    if (material == null) {
      setState(() => _error = 'Select a raw material.');
      return;
    }
    if (!quantity.isFinite || quantity <= 0) {
      setState(() => _error = 'Enter a quantity greater than zero.');
      return;
    }
    if (_type == 'OUT' && quantity > material.currentStock) {
      setState(
        () => _error =
            'Insufficient stock. Available quantity: ${material.currentStock}.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await rawMaterialApi.recordMovement(
        rawMaterialId: material.id,
        type: _type,
        quantity: quantity,
        reason: _reasonController.text.trim(),
        movedOn: _date,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock movement recorded successfully.')),
      );
      context.go('/stock-movements');
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.errorMessage(e);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = ref.watch(authProvider).can(Permission.stockRecord);

    if (!canRecord) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record Stock Movement')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 48),
                const SizedBox(height: 14),
                const Text(
                  'Access restricted',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'You do not have permission to record stock movements.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record Stock Movement')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null && _materials.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record Stock Movement')),
        body: _loadErrorState(),
      );
    }

    final isIn = _type == 'IN';
    final accent = isIn ? _green : _red;
    final tint = isIn ? _lightGreen : _lightRed;

    return Scaffold(
      appBar: AppBar(title: const Text('Record Stock Movement')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _buildHeader(),
                const SizedBox(height: 22),
                _sectionTitle(
                  'Material details',
                  'Choose the material to update',
                ),
                const SizedBox(height: 12),
                _buildMaterialPicker(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _selectedMaterial == null
                      ? const SizedBox.shrink(key: ValueKey('no-material'))
                      : Padding(
                          key: ValueKey(_selectedMaterial!.id),
                          padding: const EdgeInsets.only(top: 12),
                          child: _buildStockCard(_selectedMaterial!),
                        ),
                ),
                const SizedBox(height: 24),
                _sectionTitle(
                  'Movement details',
                  'Choose the type and quantity',
                ),
                const SizedBox(height: 12),
                _buildMovementSelector(accent, tint, isIn),
                const SizedBox(height: 18),
                _buildQuantityField(),
                const SizedBox(height: 16),
                _buildReasonField(),
                const SizedBox(height: 18),
                _buildDateSelector(),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _error == null
                      ? const SizedBox.shrink()
                      : _buildErrorBanner(_error!),
                ),
              ],
            ),
          ),
          _buildBottomAction(accent, isIn),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_green, _deepGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: const Icon(
              Icons.swap_vert_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update your inventory',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Record materials received or issued and keep your stock accurate.',
                  style: TextStyle(
                    color: Color(0xFFDCEBE4),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 37,
          margin: const EdgeInsets.only(right: 11, top: 2),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialPicker() {
    return DropdownButtonFormField<int>(
      initialValue: _materialId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Raw material *',
        hintText: 'Select a raw material',
        prefixIcon: const Icon(Icons.inventory_2_outlined),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      items: _materials
          .map(
            (material) => DropdownMenuItem<int>(
              value: material.id,
              child: Text(material.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) => setState(() {
        _materialId = value;
        _error = null;
      }),
    );
  }

  Widget _buildStockCard(RawMaterial material) {
    final isOut = _type == 'OUT';
    final quantity = _enteredQuantity;
    final projectedStock = isOut
        ? material.currentStock - quantity
        : material.currentStock + quantity;
    final canPreview = quantity.isFinite && quantity > 0;
    final isInsufficient =
        isOut && canPreview && quantity > material.currentStock;
    final previewColor = isInsufficient ? _red : _green;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: isInsufficient
            ? _lightRed.withValues(alpha: 0.75)
            : _lightGreen.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: previewColor.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.warehouse_outlined,
                  color: _green,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'CURRENT STOCK',
                  style: TextStyle(
                    color: _deepGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                _formatQuantity(material.currentStock),
                style: const TextStyle(
                  color: _deepGreen,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Divider(color: _green.withValues(alpha: 0.16), height: 1),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isInsufficient
                          ? 'Stock is insufficient'
                          : 'Projected stock balance',
                      style: TextStyle(
                        color: previewColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      canPreview
                          ? isOut
                                ? 'After issuing ${_formatQuantity(quantity)}'
                                : 'After receiving ${_formatQuantity(quantity)}'
                          : 'Enter a quantity to see the estimate',
                      style: const TextStyle(color: _deepGreen, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (canPreview && !isInsufficient)
                Text(
                  _formatQuantity(projectedStock),
                  style: const TextStyle(
                    color: _green,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              if (isInsufficient)
                const Icon(Icons.warning_amber_rounded, color: _red, size: 24),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMovementSelector(Color accent, Color tint, bool isIn) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: _movementOption(
              type: 'IN',
              title: 'Stock IN',
              subtitle: 'Receive material',
              icon: Icons.south_west_rounded,
              selected: isIn,
              selectedColor: _green,
              selectedTint: _lightGreen,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _movementOption(
              type: 'OUT',
              title: 'Stock OUT',
              subtitle: 'Issue material',
              icon: Icons.north_east_rounded,
              selected: !isIn,
              selectedColor: _red,
              selectedTint: _lightRed,
            ),
          ),
        ],
      ),
    );
  }

  Widget _movementOption({
    required String type,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required Color selectedColor,
    required Color selectedTint,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => setState(() {
        _type = type;
        _error = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 9),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.surface
              : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected
                ? selectedColor.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: selectedColor.withValues(alpha: 0.08),
                    blurRadius: 9,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: selected ? selectedTint : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected
                    ? selectedColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: selected
                    ? selectedColor
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityField() {
    return TextField(
      controller: _quantityController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Quantity *',
        hintText: 'Enter quantity',
        helperText: 'Enter an amount greater than zero',
        prefixIcon: const Icon(Icons.numbers_rounded),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildReasonField() {
    return TextField(
      controller: _reasonController,
      textCapitalization: TextCapitalization.sentences,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: 'Reason (optional)',
        hintText: 'e.g. New delivery, production usage...',
        alignLabelWithHint: true,
        prefixIcon: const Padding(
          padding: EdgeInsets.only(bottom: 22),
          child: Icon(Icons.notes_rounded),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    final dateText =
        '${_date.day.toString().padLeft(2, '0')}/'
        '${_date.month.toString().padLeft(2, '0')}/'
        '${_date.year}';

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _date,
          firstDate: DateTime(2020),
          lastDate: DateTime.now().add(const Duration(days: 1)),
        );
        if (picked != null && mounted) {
          setState(() {
            _date = picked;
            _error = null;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _lightGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.calendar_month_rounded, color: _green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Movement date',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateText,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      key: ValueKey(message),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _lightRed,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _red.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: _red, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF9F3030),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction(Color accent, bool isIn) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        13,
        16,
        13 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant
                .withValues(alpha: 0.5),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  isIn
                      ? Icons.add_circle_outline_rounded
                      : Icons.remove_circle_outline_rounded,
                ),
          label: Text(
            _saving
                ? 'Recording...'
                : isIn
                ? 'Record stock IN'
                : 'Record stock OUT',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _loadErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to load raw materials',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
