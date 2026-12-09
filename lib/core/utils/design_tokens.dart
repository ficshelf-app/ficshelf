import 'package:ficshelf/core/utils/responsive.dart';
import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  static const short = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 300);
  static const Curve curve = Curves.easeOutCubic;
}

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

abstract final class AppWeight {
  static const FontWeight light = .w300;
  static const FontWeight regular = .w400;
  static const FontWeight medium = .w500;
  static const FontWeight bold = .w700;
  static const FontWeight display = FontWeight(850);
}

class AppTypeScale {
  static const double micro = 9;
  static const double caption = 10;
}

/// Fixed-size chrome dimensions.
class AppChrome {
  static const double toolbarHeight = 64;

  static double shellScrollClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      AppSpacing.xl +
      (showsRail(context) ? 0 : toolbarHeight);

  static double toolbarScrollClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + toolbarHeight + AppSpacing.xl;
}
