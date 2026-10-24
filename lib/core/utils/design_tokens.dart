import 'package:ficshelf/core/theme/themes.dart' show Themes;
import 'package:material_ui/material_ui.dart';

class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 28;
}

class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double round = 999;
  static const double cornerJoin = 3;
}

class AppTypeScale {
  static const double tiny = 8;
  static const double micro = 9;
  static const double caption = 10;
  static const double label = 11;
  static const double compact = 12;
  static const double button = 16;
}

/// Fixed-size chrome dimensions.
class AppChrome {
  /// Height of the floating M3E toolbar pill, and of the slot that holds it.
  ///
  /// M3EToolbar sizes its pill from `M3EToolbarTheme.containerSize`, so every
  /// `SizedBox` wrapping one must match or the pill is clipped or floats
  /// off-centre in the slot. [Themes.m3e] sets the matching container size —
  /// change both together.
  static const double toolbarHeight = 64;
}

class AppSemanticColorRole {
  const new({
    required this.color,
    required this.onColor,
    required this.container,
    required this.onContainer,
  });
  final Color color;
  final Color onColor;
  final Color container;
  final Color onContainer;
}

class AppSemanticColors {
  const new({
    required this.metadata,
    required this.shelf,
    required this.reading,
    required this.finished,
    required this.abandoned,
    required this.milestone,
  });

  factory fromScheme(ColorScheme scheme) {
    return AppSemanticColors(
      metadata: AppSemanticColorRole(
        color: scheme.secondary,
        onColor: scheme.onSecondary,
        container: scheme.secondaryContainer,
        onContainer: scheme.onSecondaryContainer,
      ),
      shelf: AppSemanticColorRole(
        color: scheme.secondary,
        onColor: scheme.onSecondary,
        container: scheme.secondaryContainer,
        onContainer: scheme.onSecondaryContainer,
      ),
      reading: AppSemanticColorRole(
        color: scheme.tertiary,
        onColor: scheme.onTertiary,
        container: scheme.tertiaryContainer,
        onContainer: scheme.onTertiaryContainer,
      ),
      finished: AppSemanticColorRole(
        color: scheme.secondary,
        onColor: scheme.onSecondary,
        container: scheme.secondaryContainer,
        onContainer: scheme.onSecondaryContainer,
      ),
      abandoned: AppSemanticColorRole(
        color: Color.lerp(scheme.error, scheme.onSurfaceVariant, .45)!,
        onColor: scheme.onError,
        container: Color.lerp(scheme.errorContainer, scheme.surfaceContainerHighest, .55)!,
        onContainer: Color.lerp(scheme.onErrorContainer, scheme.onSurface, .35)!,
      ),
      milestone: AppSemanticColorRole(
        color: scheme.tertiary,
        onColor: scheme.onTertiary,
        container: scheme.tertiaryContainer,
        onContainer: scheme.onTertiaryContainer,
      ),
    );
  }
  final AppSemanticColorRole metadata;
  final AppSemanticColorRole shelf;
  final AppSemanticColorRole reading;
  final AppSemanticColorRole finished;
  final AppSemanticColorRole abandoned;
  final AppSemanticColorRole milestone;
}

extension AppSemanticColorsContext on BuildContext {
  AppSemanticColors get semanticColors => AppSemanticColors.fromScheme(Theme.of(this).colorScheme);
}
