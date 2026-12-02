import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_service.dart';
import '../../core/auth/permissions.dart';
import '../../core/native/biometric_service.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    final items = <_MoreItem>[
      if (auth.can(Permission.productView))
        const _MoreItem(
          'Products',
          Icons.category_outlined,
          '/products',
          'Inventory',
        ),
      if (auth.can(Permission.supplierView))
        const _MoreItem(
          'Suppliers',
          Icons.business_outlined,
          '/suppliers',
          'Inventory',
        ),
      if (auth.can(Permission.purchaseView))
        const _MoreItem(
          'Purchases',
          Icons.shopping_cart_outlined,
          '/purchases',
          'Inventory',
        ),
      if (auth.can(Permission.stockView))
        const _MoreItem(
          'Stock Movements',
          Icons.swap_vert_rounded,
          '/stock-movements',
          'Inventory',
        ),
      if (auth.can(Permission.productionView))
        const _MoreItem(
          'Production',
          Icons.precision_manufacturing_outlined,
          '/production-batches',
          'Operations',
        ),
      if (auth.can(Permission.employeeView))
        const _MoreItem(
          'Employees',
          Icons.badge_outlined,
          '/employees',
          'People',
        ),
      if (auth.can(Permission.driverView))
        const _MoreItem(
          'Drivers',
          Icons.local_shipping_outlined,
          '/drivers',
          'People',
        ),
      if (auth.can(Permission.salaryTypeView))
        const _MoreItem(
          'Salary Types',
          Icons.wallet_outlined,
          '/salary-types',
          'Finance',
        ),
      if (auth.can(Permission.salaryPay))
        const _MoreItem(
          'Salary Payments',
          Icons.payments_outlined,
          '/salary-payments',
          'Finance',
        ),
      if (auth.can(Permission.expenditureView))
        const _MoreItem(
          'Expenses',
          Icons.receipt_long_outlined,
          '/expenses',
          'Finance',
        ),
      if (auth.can(Permission.userView))
        const _MoreItem(
          'Users',
          Icons.manage_accounts_outlined,
          '/users',
          'Administration',
        ),
      if (auth.can(Permission.userCreate))
        const _MoreItem(
          'Invitations',
          Icons.mail_outline_rounded,
          '/invitations',
          'Administration',
        ),
    ];

    final sections = [
      'Inventory',
      'Operations',
      'Finance',
      'People',
      'Administration',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Business tools')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.82),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manage your business',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Access the tools available to your account.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          _SectionHeading(
            title: 'Security',
            subtitle: 'Protect access to your account',
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            child: BiometricLoginTile(
              email: auth.user?.email ?? '',
              onEnable: () =>
                  ref.read(authProvider.notifier).enableBiometricLogin(),
            ),
          ),

          const SizedBox(height: 22),

          for (final section in sections)
            if (items.any((item) => item.section == section)) ...[
              _SectionHeading(
                title: section,
                subtitle: _sectionDescription(section),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: items
                    .where((item) => item.section == section)
                    .map(
                      (item) => _ModuleCard(
                        item: item,
                        onTap: () => context.push(item.route),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 22),
            ],

          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 38,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No additional modules available',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Your account does not currently have access to additional tools.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _sectionDescription(String section) {
    switch (section) {
      case 'Inventory':
        return 'Products, suppliers and stock control';
      case 'Operations':
        return 'Manage production activities';
      case 'Finance':
        return 'Expenses and employee payments';
      case 'People':
        return 'Manage your workforce';
      case 'Administration':
        return 'Manage users and invitations';
      default:
        return '';
    }
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.item, required this.onTap});

  final _MoreItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: colors.primary, size: 21),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BiometricLoginTile extends StatefulWidget {
  const BiometricLoginTile({
    super.key,
    required this.email,
    required this.onEnable,
  });

  final String email;
  final Future<void> Function() onEnable;

  @override
  State<BiometricLoginTile> createState() => _BiometricLoginTileState();
}

class _BiometricLoginTileState extends State<BiometricLoginTile> {
  bool _available = false;
  bool _enabled = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final available = await BiometricService.isAvailable();
    final storedEmail = await BiometricService.storedEmail();
    final storedToken = await BiometricService.storedToken();

    if (!mounted) return;

    setState(() {
      _available = available;
      _enabled =
          available && storedEmail == widget.email && storedToken != null;
      _loading = false;
    });
  }

  Future<void> _toggle(bool value) async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      if (value) {
        final available = await BiometricService.isAvailable();

        if (!available) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Set up Face ID or fingerprint on your device first.',
                ),
              ),
            );
          }
          return;
        }

        final authenticated = await BiometricService.authenticate();

        if (!authenticated) return;

        await widget.onEnable();

        if (mounted) {
          setState(() {
            _available = true;
            _enabled = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometric login enabled')),
          );
        }
      } else {
        await BiometricService.disable();

        if (mounted) {
          setState(() => _enabled = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometric login disabled')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      secondary: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(Icons.fingerprint_rounded, color: colors.primary, size: 25),
      ),
      title: Text(
        'Biometric login',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          !_available
              ? 'Set up Face ID or fingerprint on your device'
              : _enabled
              ? 'Enabled for ${widget.email}'
              : 'Use Face ID or fingerprint on your next sign-in',
        ),
      ),
      value: _enabled,
      onChanged: _loading || !_available ? null : _toggle,
    );
  }
}

class _MoreItem {
  final String label;
  final IconData icon;
  final String route;
  final String section;

  const _MoreItem(this.label, this.icon, this.route, this.section);
}
