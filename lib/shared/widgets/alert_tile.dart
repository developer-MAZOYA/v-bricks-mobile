import 'package:flutter/material.dart';

enum AlertSeverity { info, warning, danger }

class AlertTile extends StatelessWidget {
  final String title;
  final String detail;
  final AlertSeverity severity;

  const AlertTile({super.key, required this.title, required this.detail, this.severity = AlertSeverity.info});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (severity) {
      AlertSeverity.danger => theme.colorScheme.error,
      AlertSeverity.warning => const Color(0xFFD97706),
      AlertSeverity.info => theme.colorScheme.primary,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 8, height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
