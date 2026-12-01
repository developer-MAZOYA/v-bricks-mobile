import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/customer_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/models.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});
  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  bool _loading = true;
  List<Customer> _customers = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _customers = await customerApi.list();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Customer> get _filtered => _search.isEmpty
      ? _customers
      : _customers.where((c) {
          final s = _search.toLowerCase();
          return c.name.toLowerCase().contains(s) ||
              (c.phone ?? '').toLowerCase().contains(s) ||
              (c.location ?? '').toLowerCase().contains(s);
        }).toList();

  Future<void> _openForm([Customer? existing]) async {
    final nameCtl = TextEditingController(text: existing?.name ?? '');
    final phoneCtl = TextEditingController(text: existing?.phone ?? '');
    final locCtl = TextEditingController(text: existing?.location ?? '');
    final emailCtl = TextEditingController(text: existing?.email ?? '');
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'New Customer' : 'Edit Customer',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtl,
                  decoration: const InputDecoration(labelText: 'Phone'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: locCtl,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailCtl,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setSheetState(() { saving = true; error = null; });
                          try {
                            if (existing == null) {
                              await customerApi.create(
                                name: nameCtl.text.trim(),
                                phone: phoneCtl.text.trim(),
                                location: locCtl.text.trim(),
                                email: emailCtl.text.trim(),
                              );
                            } else {
                              await customerApi.update(existing.id,
                                  name: nameCtl.text.trim(),
                                  phone: phoneCtl.text.trim(),
                                  location: locCtl.text.trim(),
                                  email: emailCtl.text.trim());
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setSheetState(() { error = ApiClient.errorMessage(e); saving = false; });
                          }
                        },
                  child: saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(existing == null ? 'Create' : 'Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canCreate = auth.can(Permission.customerCreate);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search name, phone, location',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _filtered.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 100),
                      Center(child: Text('No customers yet')),
                    ])
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = _filtered[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                            child: Text(c.name.substring(0, 1).toUpperCase(),
                                style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold)),
                          ),
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text([
                            if (c.phone != null) c.phone!,
                            if (c.location != null) c.location!,
                          ].join(' · ')),
                          onTap: auth.can(Permission.customerUpdate) ? () => _openForm(c) : null,
                        );
                      },
                    ),
            ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.person_add),
              label: const Text('New'),
            )
          : null,
    );
  }
}
