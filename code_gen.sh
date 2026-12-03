#!/usr/bin/env bash
set -euo pipefail

cd ~/vibratedbricks-mobile
mkdir -p lib/features/reports lib/core/api

# ============================================================
# 1. API
# ============================================================
cat > lib/core/api/report_api.dart <<'FILE_END'
import '../api/api_client.dart';

class ReportApi {
  Future<Map<String, dynamic>> sales(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/sales?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> receivables() async {
    final r = await ApiClient.dio.get('/api/v1/reports/receivables');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> stock() async {
    final r = await ApiClient.dio.get('/api/v1/reports/stock');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> production(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/production?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> expenses(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/expenses?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> pnl(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/pnl?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }
}

final reportApi = ReportApi();
FILE_END

# ============================================================
# 2. Reports screen — tabs + KPIs
# ============================================================
cat > lib/features/reports/reports_screen.dart <<'FILE_END'
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/report_api.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/kpi_card.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  bool _loading = true;
  String? _error;

  Map<String, dynamic>? _sales;
  Map<String, dynamic>? _receivables;
  Map<String, dynamic>? _stock;
  Map<String, dynamic>? _production;
  Map<String, dynamic>? _expenses;
  Map<String, dynamic>? _pnl;

  DateTime _from = DateTime.now().subtract(const Duration(days: 90));
  DateTime _to = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 6, vsync: this);
    _tab.addListener((_) {
      if (!_tab.indexIsChanging) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  String _iso(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final f = _iso(_from);
      final t = _iso(_to);
      switch (_tab.index) {
        case 0:
          _sales = await reportApi.sales(f, t);
          break;
        case 1:
          _receivables = await reportApi.receivables();
          break;
        case 2:
          _stock = await reportApi.stock();
          break;
        case 3:
          _production = await reportApi.production(f, t);
          break;
        case 4:
          _expenses = await reportApi.expenses(f, t);
          break;
        case 5:
          _pnl = await reportApi.pnl(f, t);
          break;
      }
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Sales'),
            Tab(text: 'Receivables'),
            Tab(text: 'Stock'),
            Tab(text: 'Production'),
            Tab(text: 'Expenses'),
            Tab(text: 'P&L'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_tab.index != 1 && _tab.index != 2)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range, size: 18),
                      label: Text(dateFmt(_from)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _from,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _from = picked);
                          _load();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range, size: 18),
                      label: Text(dateFmt(_to)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _to,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _to = picked);
                          _load();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : TabBarView(
                        controller: _tab,
                        children: [
                          _salesTab(),
                          _receivablesTab(),
                          _stockTab(),
                          _productionTab(),
                          _expensesTab(),
                          _pnlTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _salesTab() {
    final s = _sales;
    if (s == null) return const Center(child: Text('No data'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                KpiCard(label: 'Revenue', value: tzs((s['totalRevenue'] as num?)?.toDouble() ?? 0), tone: KpiTone.green, icon: Icons.trending_up),
                KpiCard(label: 'Orders', value: '${s['orderCount'] ?? 0}', tone: KpiTone.blue, icon: Icons.receipt_long),
                KpiCard(label: 'Avg order', value: tzs((s['averageOrderValue'] as num?)?.toDouble() ?? 0), tone: KpiTone.gray, icon: Icons.analytics_outlined),
                KpiCard(label: 'Outstanding', value: tzs((s['totalOutstanding'] as num?)?.toDouble() ?? 0), tone: KpiTone.red, icon: Icons.account_balance_wallet),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Top customers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          ...(s['topCustomers'] as List? ?? []).map((c) => ListTile(
                title: Text(c['customerName'] as String),
                subtitle: Text('${c['orderCount']} orders'),
                trailing: Text(tzs((c['totalSpent'] as num).toDouble()),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }

  Widget _receivablesTab() {
    final r = _receivables;
    if (r == null) return const Center(child: Text('No data'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                KpiCard(label: 'Outstanding', value: tzs((r['totalOutstanding'] as num?)?.toDouble() ?? 0), tone: KpiTone.red, icon: Icons.money_off),
                KpiCard(label: 'Unpaid orders', value: '${r['unpaidOrders'] ?? 0}', tone: KpiTone.yellow, icon: Icons.pending_actions),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Aging', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: (r['aging'] as List? ?? []).map<Widget>((b) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Text(b['bucket'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        Text(tzs((b['amount'] as num).toDouble()),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        Text('${b['orderCount']}',
                            style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('By customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          ...(r['customers'] as List? ?? []).map((c) => ListTile(
                title: Text(c['customerName'] as String),
                subtitle: Text(c['phone'] as String? ?? ''),
                trailing: Text(tzs((c['balance'] as num).toDouble()),
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.red.shade700)),
              )),
        ],
      ),
    );
  }

  Widget _stockTab() {
    final s = _stock;
    if (s == null) return const Center(child: Text('No data'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                KpiCard(label: 'Materials', value: '${s['materialCount'] ?? 0}', tone: KpiTone.blue, icon: Icons.inventory_2),
                KpiCard(label: 'Low stock', value: '${s['lowStockCount'] ?? 0}', tone: KpiTone.red, icon: Icons.warning_amber),
              ],
            ),
          ),
          ...(s['materials'] as List? ?? []).map((m) {
            final low = m['lowStock'] == true;
            return ListTile(
              title: Text(m['name'] as String),
              subtitle: Text('${m['materialType']} · Reorder at ${m['reorderLevel']}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(m['currentStock'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (low) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4)),
                      child: Text('LOW',
                          style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 9,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _productionTab() {
    final p = _production;
    if (p == null) return const Center(child: Text('No data'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                KpiCard(label: 'Batches', value: '${p['batchCount'] ?? 0}', tone: KpiTone.blue, icon: Icons.precision_manufacturing),
                KpiCard(label: 'Wastage %', value: '${((p['wastagePercent'] as num?) ?? 0).toStringAsFixed(1)}%', tone: KpiTone.yellow, icon: Icons.warning_amber),
              ],
            ),
          ),
          ...(p['byProduct'] as List? ?? []).map((b) => ListTile(
                title: Text(b['productName'] as String),
                subtitle: Text('${b['batchCount']} batches · ${((b['wastagePercent'] as num).toDouble()).toStringAsFixed(1)}% waste'),
                trailing: Text(tzs((b['costPerUnit'] as num).toDouble()),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }

  Widget _expensesTab() {
    final e = _expenses;
    if (e == null) return const Center(child: Text('No data'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: KpiCard(label: 'Total expenses', value: tzs((e['totalExpenses'] as num?)?.toDouble() ?? 0), tone: KpiTone.red, icon: Icons.money_off),
          ),
          ...(e['byCategory'] as List? ?? []).map((c) => ListTile(
                title: Text(c['categoryName'] as String),
                subtitle: Text('${c['entryCount']} entries'),
                trailing: Text(tzs((c['total'] as num).toDouble()),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }

  Widget _pnlTab() {
    final p = _pnl;
    if (p == null) return const Center(child: Text('No data'));
    final profit = (p['profit'] as num?)?.toDouble() ?? 0;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                KpiCard(label: 'Revenue', value: tzs((p['revenue'] as num?)?.toDouble() ?? 0), tone: KpiTone.green, icon: Icons.trending_up),
                KpiCard(label: 'Expenses', value: tzs((p['expenses'] as num?)?.toDouble() ?? 0), tone: KpiTone.red, icon: Icons.money_off),
                KpiCard(label: 'Salaries', value: tzs((p['salaries'] as num?)?.toDouble() ?? 0), tone: KpiTone.yellow, icon: Icons.payments_outlined),
                KpiCard(label: 'Profit', value: tzs(profit), tone: profit >= 0 ? KpiTone.green : KpiTone.red, icon: Icons.insights),
              ],
            ),
          ),
          ...(p['monthly'] as List? ?? []).map((m) {
            final mp = (m['profit'] as num).toDouble();
            return ListTile(
              title: Text(m['month'] as String),
              subtitle: Text('Rev: ${tzs((m['revenue'] as num).toDouble())}'),
              trailing: Text(tzs(mp),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: mp >= 0 ? Colors.green.shade700 : Colors.red.shade700)),
            );
          }),
        ],
      ),
    );
  }
}
FILE_END

# ============================================================
# 3. Add to More hub
# ============================================================
MORE="lib/features/more/more_screen.dart"
if [ -f "$MORE" ] && ! grep -q "Reports" "$MORE"; then
  python3 - <<'PY'
import pathlib
p = pathlib.Path("lib/features/more/more_screen.dart")
s = p.read_text()
s = s.replace(
    "if (auth.can(Permission.userView))\n        const _MoreItem('Users', Icons.shield_outlined, '/users'),",
    "if (auth.can(Permission.reportView))\n        const _MoreItem('Reports', Icons.bar_chart, '/reports'),\n      if (auth.can(Permission.userView))\n        const _MoreItem('Users', Icons.shield_outlined, '/users'),",
    1,
)
p.write_text(s)
print("==> Reports added to More hub")
PY
fi

# ============================================================
# 4. Route
# ============================================================
ROUTER="lib/core/router/app_router.dart"
if [ -f "$ROUTER" ] && ! grep -q "reports_screen" "$ROUTER"; then
  python3 - <<'PY'
import pathlib
p = pathlib.Path("lib/core/router/app_router.dart")
s = p.read_text()
s = s.replace(
    "import '../../features/users/user_list_screen.dart';",
    "import '../../features/users/user_list_screen.dart';\nimport '../../features/reports/reports_screen.dart';",
)
s = s.replace(
    "GoRoute(path: '/users', builder: (_, __) => const UserListScreen()),",
    "GoRoute(path: '/users', builder: (_, __) => const UserListScreen()),\n          GoRoute(path: '/reports', builder: (_, __) => const ReportsScreen()),",
)
p.write_text(s)
print("==> /reports route added")
PY
fi

echo ""
echo "==> flutter analyze..."
flutter analyze lib/features/reports/ 2>&1 | head -20 || true

echo ""
echo "================================================================"
echo "✅  Reports Flutter applied."
echo "  → flutter run → More → Reports"
echo "================================================================"