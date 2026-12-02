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
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - progress)),
          child: Transform.scale(scale: 0.97 + (0.03 * progress), child: child),
        ),
      ),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: foreground.withValues(alpha: 0.75),
                width: 3,
              ),
            ),
          ),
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
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: isDark ? 0.18 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 19, color: foreground),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                hint != null && hint!.isNotEmpty ? hint! : ' ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
