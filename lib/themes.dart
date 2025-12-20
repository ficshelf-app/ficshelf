import 'package:flutter/material.dart';
import 'package:system_theme/system_theme.dart';

class Themes {
  static final lightTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: Brightness.light,
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
  );

  static final darkTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: Brightness.dark,
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
  );
}
