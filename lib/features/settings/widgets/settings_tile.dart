import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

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
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    BorderRadius getRadius() {
      return .only(
        topLeft: isTop && isLeft ? const .circular(16) : const .circular(3),
        topRight: isTop && isRight ? const .circular(16) : const .circular(3),
        bottomLeft: isBottom && isLeft ? const .circular(16) : const .circular(3),
        bottomRight: isBottom && isRight ? const .circular(16) : const .circular(3),
      );
    }

    return Opacity(
      opacity: disabled ? 0.5 : 1.0,
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: getRadius(),
        clipBehavior: .antiAlias,
        child: ListTile(
          dense: true,
          leading: IconTheme(
            data: IconThemeData(
              size: 20,
              color: disabled ? scheme.onSurfaceVariant.alphaPercent(38) : scheme.onSurfaceVariant,
            ),
            child: leading,
          ),
          title: Text(
            title,
            style: typeScale.titleMedium.copyWith(
              fontWeight: .w600,
              height: 1.2,
              color: disabled ? scheme.onSurface.alphaPercent(38) : scheme.onSurface,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: typeScale.bodySmall.copyWith(
                    fontWeight: .w400,
                    height: 1.35,
                    color: disabled
                        ? scheme.onSurfaceVariant.alphaPercent(38)
                        : scheme.onSurfaceVariant.alphaPercent(90),
                  ),
                )
              : null,
          trailing: trailing,
          onTap: disabled ? null : onTap,
        ),
      ),
    ).paddingOnly(
      left: padding?.left ?? 8.0,
      right: padding?.right ?? 8.0,
      top: padding?.top ?? 0.0,
      bottom: padding?.bottom ?? 0.0,
    );
  }
}
