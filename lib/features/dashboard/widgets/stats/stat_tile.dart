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

class StatCorners {
  const new({this.top = true, this.bottom = true, this.left = true, this.right = true});
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;
}

extension StatPadding on bool {
  double get statContentPadding => this ? AppSpacing.lg : AppSpacing.md;
}

class StatTile extends StatelessWidget {
  const new({
    required this.tone,
    required this.corners,
    required this.child,
    super.key,
    this.sealIcon,
  });
  final StatTone tone;
  final IconData? sealIcon;
  final StatCorners corners;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(AppRadius.lg);
    const joined = Radius.circular(AppRadius.cornerJoin);
    final colors = tone.colorsOf(M3ETheme.of(context).colorScheme);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      color: colors.container,
      borderRadius: BorderRadius.only(
        topLeft: corners.top && corners.left ? outer : joined,
        topRight: corners.top && corners.right ? outer : joined,
        bottomLeft: corners.bottom && corners.left ? outer : joined,
        bottomRight: corners.bottom && corners.right ? outer : joined,
      ),
      child: Stack(
        children: [
          if (sealIcon != null)
            Positioned(
              top: -24,
              right: -24,
              child: M3EShapeContainer(
                kind: M3EShapeKind.cookie12Sided,
                width: 120,
                height: 120,
                color: colors.accent,
                child: Padding(
                  padding: const .only(top: AppSpacing.sm, right: AppSpacing.lg),
                  child: Center(
                    child: Icon(sealIcon, size: AppIconSize.xl, color: colors.onAccent),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}
