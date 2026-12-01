import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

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
    final isDark = theme.brightness == Brightness.dark;

    final foreground = switch (tone) {
      KpiTone.green => isDark ? const Color(0xFF73D5A6) : BrandColors.success,
      KpiTone.blue => isDark ? const Color(0xFF83BDE0) : BrandColors.info,
      KpiTone.yellow => isDark ? const Color(0xFFE9BC69) : BrandColors.warning,
      KpiTone.red => theme.colorScheme.error,
      KpiTone.gray => theme.colorScheme.onSurfaceVariant,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: isDark ? 0.18 : 0.11),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 19, color: foreground),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.1,
                ),
              ),
              if (hint != null && hint!.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ] else
                const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}
