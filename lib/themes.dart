import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:system_theme/system_theme.dart';

class Themes {
  static final _lightTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: SystemTheme.accentColor.accent,
    brightness: .light,
    inputDecorationTheme: const InputDecorationTheme(filled: true),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        .android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );

  static ThemeData get lightTheme => _lightTheme.copyWith(
    textTheme: GoogleFonts.interTextTheme(_lightTheme.textTheme),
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
    inputDecorationTheme: const InputDecorationTheme(filled: true),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        .android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );

  static ThemeData get darkTheme => _darkTheme.copyWith(
    textTheme: GoogleFonts.interTextTheme(_darkTheme.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: _darkTheme.colorScheme.surface,
      surfaceTintColor: _darkTheme.colorScheme.surface,
      scrolledUnderElevation: 3,
    ),
  );
}
