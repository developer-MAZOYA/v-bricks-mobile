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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        expenseApi.list(),
        expenseCategoriesApi.list(),
      ]);
      _items = results[0];
      _items.sort((a, b) {
        final da = a['expenseDate'] != null
            ? DateTime.tryParse(a['expenseDate'])
            : DateTime(1970);
        final db = b['expenseDate'] != null
            ? DateTime.tryParse(b['expenseDate'])
            : DateTime(1970);
        return db!.compareTo(da!);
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

  Future<void> _openForm() async {
    int? categoryId;
    final amountCtl = TextEditingController();
    final descCtl = TextEditingController();
    DateTime expenseDate = DateTime.now();
    bool saving = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Record Expenditure',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: categoryId,
                decoration: const InputDecoration(labelText: 'Category *'),
                items: _categories
                    .map<DropdownMenuItem<int>>(
                      (c) => DropdownMenuItem(
                        value: c['id'] as int,
                        child: Text(c['name'] as String),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setSheetState(() => categoryId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (TZS) *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: const Text('Expense date'),
                subtitle: Text(dateFmt(expenseDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: expenseDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) setSheetState(() => expenseDate = picked);
                },
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final amount = double.tryParse(amountCtl.text) ?? 0;
                        if (categoryId == null || amount <= 0) {
                          setSheetState(
                            () => error = 'Category and amount required',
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
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        } catch (e) {
                          setSheetState(() {
                            error = ApiClient.errorMessage(e);
                            saving = false;
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Record'),
              ),
            ],
          ),
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Expenditures')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No expenditures yet')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final e = _items[i];
                        final date = e['expenseDate'] != null
                            ? DateTime.tryParse(e['expenseDate'])
                            : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          title: Text(
                            _categoryName(e['categoryId'] as int),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            [
                              if (e['description'] != null)
                                e['description'] as String,
                              dateFmt(date),
                            ].join(' · '),
                          ),
                          trailing: Text(
                            tzs((e['amount'] as num).toDouble()),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: auth.can(Permission.expenditureRecord)
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('Record'),
            )
          : null,
    );
  }
}
