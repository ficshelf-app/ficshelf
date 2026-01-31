import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class SettingsTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool isTop;
  final bool isBottom;
  final VoidCallback? onTap;
  final bool disabled;
  final EdgeInsets? padding;
  final bool isLeft;
  final bool isRight;

  const SettingsTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isTop = false,
    this.isBottom = false,
    this.padding,
    this.isLeft = true,
    this.isRight = true,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    BorderRadius getRadius() {
      return .only(
        topLeft: isTop && isLeft ? const .circular(16) : const .circular(3),
        topRight: isTop && isRight ? const .circular(16) : const .circular(3),
        bottomLeft: isBottom && isLeft ? const .circular(16) : const .circular(3),
        bottomRight: isBottom && isRight ? const .circular(16) : const .circular(3),
      );
    }

    return Padding(
      padding: padding ?? const .symmetric(horizontal: 8),
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Material(
          color: context.surfaceContainerLow,
          borderRadius: getRadius(),
          clipBehavior: .antiAlias,
          child: ListTile(
            dense: true,
            leading: IconTheme(
              data: IconThemeData(
                size: 20,
                color: disabled
                    ? context.onSurfaceVariant.withValues(alpha: 0.38)
                    : context.onSurfaceVariant,
              ),
              child: leading,
            ),
            title: Text(
              title,
              style: context.bodyLarge?.copyWith(
                color: disabled ? context.onSurface.withValues(alpha: 0.38) : context.onSurface,
              ),
            ),
            subtitle: subtitle != null
                ? Text(
                    subtitle!,
                    style: context.bodyMedium?.copyWith(
                      color: disabled
                          ? context.onSurfaceVariant.withValues(alpha: 0.38)
                          : context.onSurfaceVariant,
                    ),
                  )
                : null,
            trailing: trailing,
            onTap: disabled ? null : onTap,
          ),
        ),
      ),
    );
  }
}
