import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/raw_material_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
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
  String? _error;
  String _search = '';
  String _selectedType = 'ALL';

  final TextEditingController _searchController = TextEditingController();

  List<StockMovement> _movements = [];
  Map<int, String> _materialNames = {};

  static const _green = Color(0xFF176B52);
  static const _lightGreen = Color(0xFFE3F0E9);
  static const _red = Color(0xFFD94B4B);
  static const _lightRed = Color(0xFFFCEAEA);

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
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final materials = await rawMaterialApi.list();
      final names = {
        for (final material in materials) material.id: material.name,
      };

      final results = await Future.wait(
        materials.map((material) => rawMaterialApi.movements(material.id)),
      );
      final all = results.expand((rows) => rows).toList();

      all.sort((a, b) {
        final dateCompare = (b.movedOn ?? DateTime(1970)).compareTo(
          a.movedOn ?? DateTime(1970),
        );
        return dateCompare != 0 ? dateCompare : b.id.compareTo(a.id);
      });

      if (!mounted) return;
      setState(() {
        _materialNames = names;
        _movements = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.errorMessage(e);
        _loading = false;
      });
    }
  }

  List<StockMovement> get _filteredMovements {
    return _movements.where((movement) {
      final matchesType =
          _selectedType == 'ALL' || movement.type == _selectedType;

      final materialName =
          _materialNames[movement.rawMaterialId] ??
          '#${movement.rawMaterialId}';

      final query = _search.trim().toLowerCase();
      final matchesSearch =
          query.isEmpty ||
          materialName.toLowerCase().contains(query) ||
          (movement.reason ?? '').toLowerCase().contains(query) ||
          movement.type.toLowerCase().contains(query);

      return matchesType && matchesSearch;
    }).toList();
  }

  num get _totalIn => _movements
      .where((movement) => movement.type == 'IN')
      .fold<num>(0, (total, movement) => total + movement.quantity);

  num get _totalOut => _movements
      .where((movement) => movement.type != 'IN')
      .fold<num>(0, (total, movement) => total + movement.quantity);

  String _quantity(num value) {
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = ref.watch(authProvider).can(Permission.stockRecord);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Movements'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: canRecord
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/stock-movements/new'),
              backgroundColor: _green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Record movement'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _errorState()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                children: [
                  _buildOverview(colors),
                  const SizedBox(height: 22),
                  _buildSectionHeading(),
                  const SizedBox(height: 12),
                  _buildSearchField(colors),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  if (_filteredMovements.isEmpty)
                    _emptyState()
                  else
                    ...List.generate(
                      _filteredMovements.length,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildMovementCard(
                          _filteredMovements[index],
                          index,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildOverview(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF176B52), Color(0xFF104B3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.swap_vertical_circle_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inventory activity',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Track materials moving in and out',
                      style: TextStyle(color: Color(0xFFDCEBE4), fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_movements.length} records',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _overviewMetric(
                  label: 'Stock received',
                  amount: _totalIn,
                  icon: Icons.south_west_rounded,
                  iconColor: const Color(0xFF9DE5B8),
                ),
              ),
              Container(
                height: 52,
                width: 1,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _overviewMetric(
                  label: 'Stock issued',
                  amount: _totalOut,
                  icon: Icons.north_east_rounded,
                  iconColor: const Color(0xFFFFC2B9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric({
    required String label,
    required num amount,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 17),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: amount.toDouble()),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Text(
            _quantity(value),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeading() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Movement history',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          '${_filteredMovements.length} results',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(ColorScheme colors) {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _search = value),
      decoration: InputDecoration(
        hintText: 'Search material, reason or type...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _search.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _search = '');
                },
                icon: const Icon(Icons.close_rounded),
              )
            : null,
        filled: true,
        fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: _green, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final filters = [
      ('ALL', 'All movements'),
      ('IN', 'Stock IN'),
      ('OUT', 'Stock OUT'),
    ];

    return Wrap(
      spacing: 8,
      children: filters.map((filter) {
        final selected = _selectedType == filter.$1;

        return ChoiceChip(
          label: Text(filter.$2),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => setState(() => _selectedType = filter.$1),
          selectedColor: _green,
          backgroundColor: Theme.of(context).colorScheme.surface,
          side: BorderSide(
            color: selected
                ? _green
                : Theme.of(context).colorScheme.outlineVariant,
          ),
          labelStyle: TextStyle(
            color: selected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMovementCard(StockMovement movement, int index) {
    final isIn = movement.type == 'IN';
    final accent = isIn ? _green : _red;
    final tint = isIn ? _lightGreen : _lightRed;
    final materialName =
        _materialNames[movement.rawMaterialId] ?? '#${movement.rawMaterialId}';

    return TweenAnimationBuilder<double>(
      key: ValueKey(movement.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index.clamp(0, 5) * 55)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant
                .withValues(alpha: 0.55),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                color: accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    materialName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    movement.reason?.trim().isNotEmpty == true
                        ? movement.reason!
                        : 'No reason provided',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        dateFmt(movement.movedOn),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isIn ? 'STOCK IN' : 'STOCK OUT',
                          style: TextStyle(
                            color: accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isIn ? '+' : '-'}${_quantity(movement.quantity)}',
              style: TextStyle(
                color: accent,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    final hasFilters = _search.isNotEmpty || _selectedType != 'ALL';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: _lightGreen,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: _green,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilters ? 'No matching movements' : 'No stock movements yet',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          Text(
            hasFilters
                ? 'Try changing your search or selected filter.'
                : 'Your recorded stock IN and OUT activities will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _search = '';
                  _selectedType = 'ALL';
                });
              },
              child: const Text('Clear filters'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 75),
        Icon(
          Icons.cloud_off_rounded,
          size: 54,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(height: 16),
        const Text(
          'Unable to load stock movements',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    );
  }
}
