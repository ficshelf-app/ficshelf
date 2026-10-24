import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class StatTile extends StatelessWidget {
  final Color? color;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;
  final Widget child;

  const StatTile({
    super.key,
    this.color,
    required this.isTop,
    required this.isBottom,
    required this.isLeft,
    required this.isRight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(AppRadius.lg);
    const joined = Radius.circular(AppRadius.cornerJoin);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: color ?? M3ETheme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.only(
        topLeft: isTop && isLeft ? outer : joined,
        topRight: isTop && isRight ? outer : joined,
        bottomLeft: isBottom && isLeft ? outer : joined,
        bottomRight: isBottom && isRight ? outer : joined,
      ),
      child: child,
    );
  }
}
