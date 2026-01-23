import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class SettingsTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool first;
  final bool last;
  final VoidCallback? onTap;

  const SettingsTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.first = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    BorderRadius getRadius() {
      if (first && last) return .circular(16);
      if (first) {
        return const .only(
          topLeft: .circular(16),
          topRight: .circular(16),
          bottomLeft: .circular(3),
          bottomRight: .circular(3),
        );
      }
      if (last) {
        return const .only(
          topLeft: .circular(3),
          topRight: .circular(3),
          bottomLeft: .circular(16),
          bottomRight: .circular(16),
        );
      }
      return .circular(3);
    }

    return Padding(
      padding: const .symmetric(horizontal: 8),
      child: Material(
        color: context.surfaceContainerLow,
        borderRadius: getRadius(),
        clipBehavior: .antiAlias,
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
