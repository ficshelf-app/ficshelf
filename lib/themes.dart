import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:system_theme/system_theme.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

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
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _lightTheme.colorScheme.surfaceContainerHigh,
      contentPadding: const .symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: .circular(12), borderSide: .none),
      enabledBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(
          color: _lightTheme.colorScheme.onSurfaceVariant.alphaPercent(31),
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: _lightTheme.colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: _lightTheme.colorScheme.error, width: 1.5),
      ),
      helperStyle: const TextStyle(fontSize: 12),
      labelStyle: TextStyle(color: _lightTheme.colorScheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: _lightTheme.colorScheme.primary),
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
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _darkTheme.colorScheme.surfaceContainerHigh,
      contentPadding: const .symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: .circular(12), borderSide: .none),
      enabledBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(
          color: _darkTheme.colorScheme.onSurfaceVariant.alphaPercent(31),
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: _darkTheme.colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: _darkTheme.colorScheme.error, width: 1.5),
      ),
      helperStyle: const TextStyle(fontSize: 12),
      labelStyle: TextStyle(color: _darkTheme.colorScheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: _darkTheme.colorScheme.onSurfaceVariant),
    ),
  );
}
