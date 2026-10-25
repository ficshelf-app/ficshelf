import 'package:flutter/widgets.dart';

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
  static const double xxl = 28;
  static const double round = 999;
  static const double cornerJoin = 3;
}

class AppIconSize {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 40;
  static const double hero = 120;
}

class AppTypeScale {
  static const double micro = 9;
  static const double caption = 10;
}

/// Fixed-size chrome dimensions.
class AppChrome {
  /// Height of the floating M3E toolbar pill, and of the slot that holds it.
  ///
  /// M3EToolbar sizes its pill from the package's fixed
  /// `M3EToolbarTokens.containerSize` (64), so every `SizedBox` wrapping one
  /// must match or the pill is clipped or floats off-centre in the slot.
  static const double toolbarHeight = 64;

  static double shellScrollClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + toolbarHeight + AppSpacing.xl;
}
