import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/invitation_api.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/models/invitation.dart';
import '../../core/utils/formatters.dart';

class InvitationListScreen extends ConsumerStatefulWidget {
  const InvitationListScreen({super.key});
  @override
  ConsumerState<InvitationListScreen> createState() =>
      _InvitationListScreenState();
}

class _InvitationListScreenState extends ConsumerState<InvitationListScreen> {
  bool _loading = true;
  List<Invitation> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _items = await invitationApi.list();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openInvite() async {
    final nameCtl = TextEditingController();
    final emailCtl = TextEditingController();
    String role = 'SALESMAN';
    bool saving = false;
    String? error;

    const roles = [
      'BOSS',
      'MANAGER',
      'ADMIN',
      'SALESMAN',
      'STOREKEEPER',
      'DRIVER',
      'CUSTOMER',
    ];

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
                'Invite User',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'They will receive an email to set their password.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtl,
                decoration: const InputDecoration(labelText: 'Full name *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email *'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role *'),
                items: roles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setSheetState(() => role = v!),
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
                        if (nameCtl.text.trim().isEmpty ||
                            emailCtl.text.trim().isEmpty) {
                          setSheetState(
                            () => error = 'Name and email required',
                          );
                          return;
                        }
                        setSheetState(() {
                          saving = true;
                          error = null;
                        });
                        try {
                          await invitationApi.create(
                            email: emailCtl.text.trim(),
                            fullName: nameCtl.text.trim(),
                            role: role,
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
                    : const Text('Send invitation'),
              ),
            ],
          ),
        ),
      ),
    );
    await _load();
  }

  Future<void> _revoke(Invitation inv) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Revoke invitation for ${inv.fullName}?'),
        content: const Text('The link will stop working.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await invitationApi.revoke(inv.id);
        await _load();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final canInvite = auth.can(Permission.userCreate);

    return Scaffold(
      appBar: AppBar(title: const Text('Invitations')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 100),
                        Center(
                          child: Column(
                            children: [
                              const Text('📨', style: TextStyle(fontSize: 48)),
                              const SizedBox(height: 8),
                              Text(
                                'No pending invitations',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (_, i) {
                        final inv = _items[i];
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
                            backgroundColor: inv.expired
                                ? Theme.of(context).colorScheme.errorContainer
                                : Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                            child: Icon(
                              inv.expired
                                  ? Icons.error_outline
                                  : Icons.mail_outline,
                              color: inv.expired
                                  ? Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            inv.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${inv.email} · ${inv.role}\n'
                            'Sent ${dateFmt(inv.createdAt)} · '
                            'Expires ${dateFmt(inv.expiresAt)}',
                          ),
                          isThreeLine: true,
                          trailing: canInvite
                              ? IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  onPressed: () => _revoke(inv),
                                )
                              : null,
                        );
                      },
                    ),
            ),
      floatingActionButton: canInvite
          ? FloatingActionButton.extended(
              onPressed: _openInvite,
              icon: const Icon(Icons.person_add),
              label: const Text('Invite User'),
            )
          : null,
    );
  }
}
