import 'package:flutter/material.dart';

enum KpiTone { green, blue, yellow, red, gray }

class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? hint;
  final KpiTone tone;
  final IconData icon;

  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.tone = KpiTone.gray,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = switch (tone) {
      KpiTone.green => (const Color(0xFFDCFCE7), const Color(0xFF16A34A)),
      KpiTone.blue => (const Color(0xFFDBEAFE), const Color(0xFF2563EB)),
      KpiTone.yellow => (const Color(0xFFFEF3C7), const Color(0xFFD97706)),
      KpiTone.red => (const Color(0xFFFEE2E2), const Color(0xFFDC2626)),
      KpiTone.gray => (theme.colorScheme.surfaceContainerHighest, theme.colorScheme.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 18, color: fg),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
