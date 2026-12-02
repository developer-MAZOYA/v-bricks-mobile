import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/expense_api.dart';
import '../../core/api/master_data_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/utils/formatters.dart';

class ExpenseListScreen extends ConsumerStatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  ConsumerState<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends ConsumerState<ExpenseListScreen> {
  bool _loading = true;
  List<dynamic> _items = [];
  List<dynamic> _categories = [];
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
        expenseApi.list(),
        expenseCategoriesApi.list(),
      ]);
      _items = results[0];
      _items.sort((a, b) {
        final da = a['expenseDate'] != null
            ? DateTime.tryParse(a['expenseDate'].toString())
            : DateTime(1970);
        final db = b['expenseDate'] != null
            ? DateTime.tryParse(b['expenseDate'].toString())
            : DateTime(1970);
        return (db ?? DateTime(1970)).compareTo(da ?? DateTime(1970));
      });
      _categories = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _categoryName(int id) {
    try {
      return _categories.firstWhere((c) => c['id'] == id)['name'];
    } catch (_) {
      return '#$id';
    }
  }

  double _amount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<dynamic> get _filteredItems {
    if (_search.trim().isEmpty) return _items;

    final query = _search.toLowerCase().trim();
    return _items.where((expense) {
      final categoryId = expense['categoryId'] as int?;
      final category = categoryId == null ? '' : _categoryName(categoryId);
      final description = expense['description']?.toString() ?? '';
      final date = expense['expenseDate']?.toString() ?? '';
      final amount = _amount(expense['amount']).toString();

      return category.toLowerCase().contains(query) ||
          description.toLowerCase().contains(query) ||
          date.toLowerCase().contains(query) ||
          amount.contains(query);
    }).toList();
  }

  double get _totalExpenses =>
      _items.fold<double>(0, (total, item) => total + _amount(item['amount']));

  Future<void> _openForm() async {
    int? categoryId;
    final amountCtl = TextEditingController();
    final descCtl = TextEditingController();
    DateTime expenseDate = DateTime.now();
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
                maxHeight: MediaQuery.of(ctx).size.height * 0.90,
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
                              Icons.receipt_long_rounded,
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
                                  'Record expenditure',
                                  style: Theme.of(ctx).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Add a business expense record',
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
                      _formSectionTitle(ctx, 'EXPENSE DETAILS'),
                      const SizedBox(height: 11),
                      DropdownButtonFormField<int>(
                        initialValue: categoryId,
                        isExpanded: true,
                        decoration: inputDecoration(
                          'Expense category *',
                          Icons.category_outlined,
                        ),
                        items: _categories
                            .map<DropdownMenuItem<int>>(
                              (c) => DropdownMenuItem(
                                value: c['id'] as int,
                                child: Text(c['name'] as String),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => categoryId = value),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: amountCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Amount (TZS) *',
                          Icons.payments_outlined,
                          hint: 'Enter expense amount',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: descCtl,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 3,
                        minLines: 2,
                        decoration: inputDecoration(
                          'Description',
                          Icons.notes_rounded,
                          hint: 'What was this expense for?',
                        ),
                      ),
                      const SizedBox(height: 23),
                      _formSectionTitle(ctx, 'DATE'),
                      const SizedBox(height: 11),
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
                              initialDate: expenseDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                            );
                            if (picked != null) {
                              setSheetState(() => expenseDate = picked);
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
                                        'Expense date',
                                        style: Theme.of(ctx)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        dateFmt(expenseDate),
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
                                  final amount =
                                      double.tryParse(amountCtl.text) ?? 0;

                                  if (categoryId == null || amount <= 0) {
                                    setSheetState(
                                      () => error =
                                          'Category and amount required',
                                    );
                                    return;
                                  }

                                  setSheetState(() {
                                    saving = true;
                                    error = null;
                                  });

                                  try {
                                    await expenseApi.record(
                                      categoryId: categoryId!,
                                      amount: amount,
                                      description: descCtl.text.trim(),
                                      expenseDate: expenseDate,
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
                            saving ? 'Saving expense...' : 'Record expenditure',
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
      amountCtl.dispose();
      descCtl.dispose();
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

  Widget _summaryCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary,
            Color.lerp(colors.primary, const Color(0xFF103F32), 0.65)!,
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            top: -15,
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: 115,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD5A64B),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  const Icon(
                    Icons.trending_down_rounded,
                    color: Colors.white70,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'TOTAL RECORDED EXPENDITURE',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white70,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: const Color(0xFFD5A64B),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tzs(_totalExpenses),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Across all recorded expenses',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 19),
              Row(
                children: [
                  _summaryValue(context, '${_items.length}', 'Records'),
                  Container(
                    height: 30,
                    width: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 19),
                    color: Colors.white24,
                  ),
                  _summaryValue(context, '${_categories.length}', 'Categories'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(BuildContext context, String value, String label) {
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

  Widget _expenseCard(BuildContext context, dynamic expense, int index) {
    final colors = Theme.of(context).colorScheme;
    final categoryId = expense['categoryId'] as int?;
    final category = categoryId == null
        ? 'Unknown category'
        : _categoryName(categoryId);
    final description = expense['description']?.toString() ?? '';
    final date = expense['expenseDate'] != null
        ? DateTime.tryParse(expense['expenseDate'].toString())
        : null;
    final amount = _amount(expense['amount']);

    return TweenAnimationBuilder<double>(
      key: ValueKey(expense['id'] ?? '$index-$category'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index % 5) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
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
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.errorContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                color: const Color(0xFFB8872E),
                size: 23,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 6),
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'AMOUNT',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    letterSpacing: 0.6,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  tzs(amount),
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: colors.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, {required bool searching}) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 55),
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
                    : Icons.receipt_long_outlined,
                size: 42,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 19),
            Text(
              searching ? 'No matching expenses' : 'No expenses recorded yet',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              searching ? 'Try another category, description or search term.' : 'Your business expenditure records will appear here when you add them.',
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
    final items = _filteredItems;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Expenditures',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh expenses',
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
                  _summaryCard(context),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Expense history',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '${items.length} records',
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
                      hintText: 'Search category or description...',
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
                  if (items.isEmpty)
                    _emptyState(context, searching: _search.isNotEmpty)
                  else
                    ...items.asMap().entries.map(
                      (entry) => _expenseCard(context, entry.value, entry.key),
                    ),
                ],
              ),
            ),
      floatingActionButton: auth.can(Permission.expenditureRecord)
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Record Expense',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }
}
