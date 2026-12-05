import 'package:material_ui/material_ui.dart';

final class WrappedPalette {
  const new({
    required this.background,
    required this.foreground,
    required this.accent,
    Color? muted,
  }) : muted = muted ?? foreground;

  final Color background;
  final Color foreground;
  final Color accent;
  final Color muted;

  bool get isLight => background.computeLuminance() > 0.5;

  static const navyFoil = WrappedPalette(
    background: Color(0xFF112A4C),
    foreground: Color(0xFFF1EAE0),
    accent: Color(0xFFE7D192),
  );
  static const paper = WrappedPalette(
    background: Color(0xFFF1EAE0),
    foreground: Color(0xFF112540),
    accent: Color(0xFF5A1E2D),
  );
  static const oxblood = WrappedPalette(
    background: Color(0xFF5A1E2D),
    foreground: Color(0xFFF2EAE1),
    accent: Color(0xFFEBD08A),
    muted: Color(0xFFCCB7B4),
  );
  static const surface = WrappedPalette(
    background: Color(0xFFFDF8FD),
    foreground: Color(0xFF00306B),
    accent: Color(0xFF7B3D2B),
    muted: Color(0xFF535F70),
  );
  static const charcoal = WrappedPalette(
    background: Color(0xFF222730),
    foreground: Color(0xFFEDEAE3),
    accent: Color(0xFFE6BD7E),
    muted: Color(0xFFDCE3EE),
  );
  static const plum = WrappedPalette(
    background: Color(0xFF42294A),
    foreground: Color(0xFFF2EBEB),
    accent: Color(0xFFEAC7B8),
  );
  static const rust = WrappedPalette(
    background: Color(0xFF7B3D2B),
    foreground: Color(0xFFF3ECE0),
    accent: Color(0xFFF3E2BE),
  );
  static const sage = WrappedPalette(
    background: Color(0xFFEFEAE0),
    foreground: Color(0xFF143027),
    accent: Color(0xFF1D4336),
    muted: Color(0xFF4B5F55),
  );
  static const slate = WrappedPalette(
    background: Color(0xFF2A425E),
    foreground: Color(0xFFF0ECE4),
    accent: Color(0xFFEAEFF6),
    muted: Color(0xFFBFC2C3),
  );
  static const forest = WrappedPalette(
    background: Color(0xFF1D4336),
    foreground: Color(0xFFEFEAE0),
    accent: Color(0xFFE6CC8C),
    muted: Color(0xFFBBC0B6),
  );
  static const forestDeep = WrappedPalette(
    background: Color(0xFF122C23),
    foreground: Color(0xFFEFEAE0),
    accent: Color(0xFFE6CC8C),
    muted: Color(0xFFBBC0B6),
  );
  static const cocoa = WrappedPalette(
    background: Color(0xFF3B2821),
    foreground: Color(0xFFF2EAE0),
    accent: Color(0xFFE6BD7E),
    muted: Color(0xFFC4BAB0),
  );
  static const blush = WrappedPalette(
    background: Color(0xFFF2EAE1),
    foreground: Color(0xFF3D131E),
    accent: Color(0xFF7B3D2B),
  );
  static const midnight = WrappedPalette(
    background: Color(0xFF00306B),
    foreground: Color(0xFFFDF8FD),
    accent: Color(0xFFE7D192),
  );
}

abstract final class WrappedColors {
  static const plumInk = Color(0xFF2F1C36);
  static const trackOnLight = Color(0xFF14171F);
  static const trackOnDark = Color(0xFFFFFFFF);
}

abstract final class WrappedSpace {
  static const double hairline = 2;
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double gutter = 28;
  static const double section = 32;
  static const double sectionLarge = 40;
}

abstract final class WrappedRadius {
  static const double joint = 3;
  static const double bar = 4;
  static const double chip = 8;
  static const double group = 16;
  static const double card = 24;
  static const double hero = 28;
  static const double pill = 999;
}
