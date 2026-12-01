import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dashboard_api.dart';
import '../../core/auth/auth_service.dart';
import '../../core/models/models.dart';
import '../../shared/widgets/dashboard_header.dart';
import '../../shared/widgets/responsive_kpi_grid.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/alert_tile.dart';

class StoreDashboard extends ConsumerStatefulWidget {
  const StoreDashboard({super.key});
  @override
  ConsumerState<StoreDashboard> createState() => _StoreDashboardState();
}

class _StoreDashboardState extends ConsumerState<StoreDashboard> {
  bool _loading = true;
  List<RawMaterial> _materials = [];
  List<dynamic> _batches = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        dashboardApi.rawMaterials(),
        dashboardApi.productionBatches(),
      ]);
      _materials = results[0] as List<RawMaterial>;
      _batches = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final low = _materials.where((m) => m.lowStock).toList();
    final today = DateTime.now();
    final todayBatches = _batches.where((b) {
      final d = b['producedOn'];
      if (d == null) return false;
      final dt = DateTime.tryParse(d);
      return dt != null &&
          dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
    }).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: DashboardHeader(
                    name: auth.user!.fullName.split(' ').first,
                    subtitle: 'Stock, supply, and production',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ResponsiveKpiGrid(
                    children: [
                      KpiCard(
                        label: 'Materials',
                        value: '${_materials.length}',
                        tone: KpiTone.blue,
                        icon: Icons.inventory_2,
                      ),
                      KpiCard(
                        label: 'Low stock',
                        value: '${low.length}',
                        hint: 'restock needed',
                        tone: KpiTone.red,
                        icon: Icons.warning_amber,
                      ),
                      KpiCard(
                        label: 'Batches today',
                        value: '$todayBatches',
                        tone: KpiTone.green,
                        icon: Icons.precision_manufacturing,
                      ),
                      KpiCard(
                        label: 'Products',
                        value: '${_batches.length}',
                        tone: KpiTone.gray,
                        icon: Icons.category,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.add_shopping_cart),
                          label: const Text('Purchase'),
                          onPressed: () => context.push('/purchases/new'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.swap_vert),
                          label: const Text('Movement'),
                          onPressed: () => context.push('/stock-movements/new'),
                        ),
                      ),
                    ],
                  ),
                ),
                if (low.isNotEmpty) ...[
                  SectionHeader(title: 'Restock alerts'),
                  ...low.map(
                    (m) => AlertTile(
                      title: m.name,
                      detail:
                          'Stock: ${m.currentStock} · Reorder at ${m.reorderLevel}',
                      severity: m.currentStock == 0
                          ? AlertSeverity.danger
                          : AlertSeverity.warning,
                    ),
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                const Flexible(
                                  child: Text(
                                    'All materials at healthy levels',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Nothing to restock.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                SectionHeader(title: 'Material stock'),
                ..._materials.map(
                  (m) => ListTile(
                    title: Text(m.name),
                    subtitle: Text('Reorder at ${m.reorderLevel}'),
                    trailing: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${m.currentStock}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (m.lowStock)
                          Text(
                            'LOW',
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}
