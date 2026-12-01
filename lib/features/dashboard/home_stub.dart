import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_service.dart';
import '../../core/theme/theme_controller.dart';

class HomeStub extends ConsumerWidget {
  const HomeStub({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: Icon(
              ref.watch(themeProvider) == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: () => ref.read(themeProvider.notifier).toggle(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome back,', style: theme.textTheme.bodyMedium),
            Text(
              auth.user!.fullName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Chip(
              label: Text('Role: ${auth.user!.role}'),
              backgroundColor: theme.colorScheme.primaryContainer,
            ),
            const SizedBox(height: 40),
            const Text(
              'M2 will replace this with role-specific dashboards:\n'
              '• Boss/Admin/Manager: KPIs, revenue chart, alerts\n'
              '• Salesman: orders, unpaid, quick-create\n'
              '• Storekeeper: stock alerts, purchases\n'
              '• Driver: assigned deliveries\n'
              '• Customer: my orders',
            ),
          ],
        ),
      ),
    );
  }
}
