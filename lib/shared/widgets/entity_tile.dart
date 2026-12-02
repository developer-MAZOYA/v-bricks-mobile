import 'package:material_ui/material_ui.dart';

class EntityTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? trailing;
  final IconData? leadingIcon;
  final Color? leadingColor;
  final VoidCallback? onTap;

  const EntityTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leadingIcon,
    this.leadingColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: leadingIcon == null
          ? null
          : CircleAvatar(
              backgroundColor:
                  (leadingColor ?? Theme.of(context).colorScheme.primary)
                      .withOpacity(0.15),
              child: Icon(
                leadingIcon,
                color: leadingColor ?? Theme.of(context).colorScheme.primary,
                size: 20,
              ),
            ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing == null
          ? (onTap != null ? const Icon(Icons.chevron_right) : null)
          : Text(
              trailing!,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
      onTap: onTap,
    );
  }
}
