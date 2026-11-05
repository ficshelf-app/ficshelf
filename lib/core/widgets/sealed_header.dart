import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Decorative shaped badge with a centered icon, nudged by [padding] to sit
/// optically inside the part of the shape that stays visible.
class SealBadge extends StatelessWidget {
  const new({
    required this.kind,
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.padding,
    super.key,
    this.width = 120,
    this.height = 120,
  });
  final M3EShapeKind kind;
  final Color color;
  final IconData icon;
  final Color iconColor;
  final EdgeInsets padding;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return M3EShapeContainer(
      kind: kind,
      width: width,
      height: height,
      color: color,
      child: Padding(
        padding: padding,
        child: Center(
          child: Icon(icon, size: AppIconSize.xl, color: iconColor),
        ),
      ),
    );
  }
}

class SealedHeader extends StatelessWidget {
  const new({
    required this.color,
    required this.seal,
    required this.child,
    super.key,
    this.sealTop = -24,
    this.sealRight = -24,
    this.padding = const .all(AppSpacing.xl),
  });
  static const double sealTextClearance = 88;

  final Color color;
  final Widget seal;
  final double sealTop;
  final double sealRight;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: .circular(AppRadius.xxl),
      child: Stack(
        children: [
          Container(width: double.infinity, color: color, padding: padding, child: child),
          Positioned(top: sealTop, right: sealRight, child: seal),
        ],
      ),
    );
  }
}
