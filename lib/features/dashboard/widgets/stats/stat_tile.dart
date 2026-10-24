import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef StatColors = ({Color container, Color onContainer, Color accent, Color onAccent});

enum StatTone {
  primary,
  secondary,
  tertiary;

  StatColors colorsOf(M3EColorScheme scheme) => switch (this) {
    primary => (
      container: scheme.primaryContainer,
      onContainer: scheme.onPrimaryContainer,
      accent: scheme.primary,
      onAccent: scheme.onPrimary,
    ),
    secondary => (
      container: scheme.secondaryContainer,
      onContainer: scheme.onSecondaryContainer,
      accent: scheme.secondary,
      onAccent: scheme.onSecondary,
    ),
    tertiary => (
      container: scheme.tertiaryContainer,
      onContainer: scheme.onTertiaryContainer,
      accent: scheme.tertiary,
      onAccent: scheme.onTertiary,
    ),
  };
}

class StatTile extends StatelessWidget {
  final StatTone tone;
  final IconData? sealIcon;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;
  final Widget child;

  const StatTile({
    super.key,
    required this.tone,
    this.sealIcon,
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
    final colors = tone.colorsOf(M3ETheme.of(context).colorScheme);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.container,
      borderRadius: BorderRadius.only(
        topLeft: isTop && isLeft ? outer : joined,
        topRight: isTop && isRight ? outer : joined,
        bottomLeft: isBottom && isLeft ? outer : joined,
        bottomRight: isBottom && isRight ? outer : joined,
      ),
      child: Stack(
        children: [
          if (sealIcon != null)
            Positioned(
              top: -24,
              right: -24,
              child: M3EShapeContainer(
                kind: M3EShapeKind.cookie6Sided,
                width: 120,
                height: 120,
                color: colors.accent,
                child: Padding(
                  padding: const .only(top: 18, right: 16),
                  child: Center(child: Icon(sealIcon, size: 40, color: colors.onAccent)),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}
