import 'package:flutter/material.dart';
import 'package:system_theme/system_theme.dart';

class Themes {
  static final lightTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: .light,
    inputDecorationTheme: const InputDecorationTheme(filled: true),
  );

  static final darkTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: .dark,
    inputDecorationTheme: const InputDecorationTheme(filled: true),
  );
}
