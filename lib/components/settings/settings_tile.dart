import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class SettingsTile extends StatelessWidget {
  final int index;
  final int total;
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SettingsTile({
    super.key,
    required this.index,
    required this.total,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    BorderRadius getRadius() {
      if (total <= 1) return BorderRadius.circular(16);
      if (index == 0) {
        return const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(3),
          bottomRight: Radius.circular(3),
        );
      }
      if (index == total - 1) {
        return const BorderRadius.only(
          topLeft: Radius.circular(3),
          topRight: Radius.circular(3),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        );
      }
      return BorderRadius.circular(3);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: context.surfaceContainerLow,
        borderRadius: getRadius(),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          leading: IconTheme(
            data: IconThemeData(size: 20, color: context.onSurfaceVariant),
            child: leading,
          ),
          title: Text(title, style: context.bodyLarge),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                )
              : null,
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    );
  }
}
