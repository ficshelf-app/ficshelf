import 'package:flutter/material.dart';
import 'package:system_theme/system_theme.dart';

class Themes {
  static final _lightTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: .light,
  );

  static ThemeData get lightTheme => _lightTheme.copyWith(
    inputDecorationTheme: const InputDecorationTheme(filled: true),
    appBarTheme: AppBarTheme(
      backgroundColor: _lightTheme.colorScheme.surface,
      surfaceTintColor: _lightTheme.colorScheme.surface,
      scrolledUnderElevation: 3,
    ),
  );

  static final _darkTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: .dark,
  );

  static ThemeData get darkTheme => _darkTheme.copyWith(
    inputDecorationTheme: const InputDecorationTheme(filled: true),
    appBarTheme: AppBarTheme(
      backgroundColor: _darkTheme.colorScheme.surface,
      surfaceTintColor: _darkTheme.colorScheme.surface,
      scrolledUnderElevation: 3,
    ),
  );
}
