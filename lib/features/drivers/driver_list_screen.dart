import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/master_data_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';

class DriverListScreen extends ConsumerStatefulWidget {
  const DriverListScreen({super.key});
  @override
  ConsumerState<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends ConsumerState<DriverListScreen> {
  bool _loading = true;
  List<dynamic> _items = [];
  List<dynamic> _employees = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        driversApi.list(),
        employeesApi.list(),
      ]);
      _items = results[0];
      _employees = results[1];
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _employeeName(int id) {
    try {
      return _employees.firstWhere((e) => e['id'] == id)['fullName'];
    } catch (_) {
      return '#$id';
    }
  }

  Future<void> _openForm([Map<String, dynamic>? existing]) async {
    int? employeeId = existing?['employeeId'];
    final licenseCtl = TextEditingController(
      text: existing?['licenseNo'] ?? '',
    );
    final vehicleCtl = TextEditingController(
      text: existing?['vehicleAssigned'] ?? '',
    );
    bool saving = false;
    String? error;

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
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
                existing == null ? 'New Driver' : 'Edit Driver',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: employeeId,
                decoration: const InputDecoration(labelText: 'Employee *'),
                items: _employees
                    .map<DropdownMenuItem<int>>(
                      (e) => DropdownMenuItem(
                        value: e['id'] as int,
                        child: Text(
                          '${e['fullName']}${e['position'] != null ? ' · ${e['position']}' : ''}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setSheetState(() => employeeId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: licenseCtl,
                decoration: const InputDecoration(labelText: 'License №'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: vehicleCtl,
                decoration: const InputDecoration(
                  labelText: 'Vehicle assigned',
                ),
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
                        if (employeeId == null) {
                          setSheetState(() => error = 'Select employee');
                          return;
                        }
                        setSheetState(() {
                          saving = true;
                          error = null;
                        });
                        try {
                          final body = {
                            'employeeId': employeeId,
                            'licenseNo': licenseCtl.text.trim(),
                            'vehicleAssigned': vehicleCtl.text.trim(),
                          };
                          if (existing == null) {
                            await driversApi.create(body);
                          } else {
                            await driversApi.update(
                              existing['id'] as int,
                              body,
                            );
                          }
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
                    : Text(existing == null ? 'Create' : 'Save'),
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
      appBar: AppBar(title: const Text('Drivers')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('No drivers yet')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (_, i) {
                        final d = _items[i];
                        return ListTile(
                          tileColor: Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              Icons.drive_eta,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            _employeeName(d['employeeId'] as int),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            [
                              if (d['licenseNo'] != null)
                                'Lic: ${d['licenseNo']}',
                              if (d['vehicleAssigned'] != null)
                                d['vehicleAssigned'],
                            ].join(' · '),
                          ),
                          onTap: auth.can(Permission.driverUpdate)
                              ? () => _openForm(d)
                              : null,
                        );
                      },
                    ),
            ),
      floatingActionButton: auth.can(Permission.driverCreate)
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('New Driver'),
            )
          : null,
    );
  }
}
