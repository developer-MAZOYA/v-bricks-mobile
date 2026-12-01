import 'package:flutter/material.dart';
import '../../core/models/order.dart';
import '../../core/utils/formatters.dart';

class OrderTile extends StatelessWidget {
  final Order order;
  final String customerName;
  final VoidCallback? onTap;

  const OrderTile({
    super.key,
    required this.order,
    required this.customerName,
    this.onTap,
  });

  Color _statusColor(BuildContext ctx) {
    final cs = Theme.of(ctx).colorScheme;
    switch (order.status) {
      case OrderStatus.pending: return cs.tertiary;
      case OrderStatus.inProduction: return cs.primary;
      case OrderStatus.ready: return cs.secondary;
      case OrderStatus.delivered: return const Color(0xFF16A34A);
      case OrderStatus.paid: return const Color(0xFF16A34A);
      case OrderStatus.cancelled: return cs.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _statusColor(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${order.id} · $customerName',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    orderStatusLabel(order.status),
                    style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dateShort(order.orderDate),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                Text(
                  tzs(order.totalAmount),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (order.balance > 0) ...[
              const SizedBox(height: 2),
              Text(
                'Balance: ${tzs(order.balance)}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
