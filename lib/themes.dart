import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:system_theme/system_theme.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';

class Themes {
  static InputDecorationTheme _inputDecorationTheme(
    ColorScheme colorScheme, {
    required bool usePrimaryFloatingLabel,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerHigh,
      contentPadding: const .symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: .circular(12), borderSide: .none),
      enabledBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: colorScheme.onSurfaceVariant.alphaPercent(31), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      helperStyle: const TextStyle(fontSize: AppTypeScale.compact),
      labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(
        color: usePrimaryFloatingLabel ? colorScheme.primary : colorScheme.onSurfaceVariant,
      ),
    );
  }

  static final _lightTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: kIsWeb ? SystemTheme.fallbackColor : SystemTheme.accentColor.accent,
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
    inputDecorationTheme: _inputDecorationTheme(
      _lightTheme.colorScheme,
      usePrimaryFloatingLabel: true,
    ),
    extensions: [
      DatePickerPlusTheme(
        headerTheme: HeaderTheme(
          leadingDateTextStyle: GoogleFonts.inter(fontSize: 18, fontWeight: .w600),
        ),
        daysPickerTheme: DaysPickerTheme(
          enabledCellsTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedCellTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _lightTheme.colorScheme.onPrimary,
          ),
          currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
        ),
        rangePickerTheme: RangePickerTheme(
          enabledCellsTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedCellsTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _lightTheme.colorScheme.onPrimaryContainer,
          ),
          currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedEdgeCellTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _lightTheme.colorScheme.onPrimary,
          ),
        ),
      ),
    ],
  );

  static final _darkTheme = ThemeData(
    useMaterial3: true,
    colorSchemeSeed: kIsWeb ? SystemTheme.fallbackColor : SystemTheme.accentColor.accent,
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
    inputDecorationTheme: _inputDecorationTheme(
      _darkTheme.colorScheme,
      usePrimaryFloatingLabel: false,
    ),
    extensions: [
      DatePickerPlusTheme(
        headerTheme: HeaderTheme(
          leadingDateTextStyle: GoogleFonts.inter(fontSize: 18, fontWeight: .w600),
        ),
        daysPickerTheme: DaysPickerTheme(
          enabledCellsTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedCellTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _darkTheme.colorScheme.onPrimary,
          ),
          currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
        ),
        rangePickerTheme: RangePickerTheme(
          enabledCellsTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedCellsTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _darkTheme.colorScheme.onPrimaryContainer,
          ),
          currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
          selectedEdgeCellTextStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: .w600,
            color: _darkTheme.colorScheme.onPrimary,
          ),
        ),
      ),
    ],
  );
}
