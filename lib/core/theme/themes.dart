import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:system_theme/system_theme.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';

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

  static ThemeData get lightTheme => _buildTheme(.light, usePrimaryFloatingLabel: true);
  static ThemeData get darkTheme => _buildTheme(.dark, usePrimaryFloatingLabel: false);

  static ThemeData _buildTheme(Brightness brightness, {required bool usePrimaryFloatingLabel}) {
    final base = ThemeData(
      useMaterial3: true,
      colorSchemeSeed: kIsWeb ? SystemTheme.fallbackColor : SystemTheme.accentColor.accent,
      brightness: brightness,
      inputDecorationTheme: const InputDecorationTheme(filled: true),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          .android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );

    final cs = base.colorScheme;
    final onPrimary = cs.onPrimary;
    final onPrimaryContainer = cs.onPrimaryContainer;

    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        surfaceTintColor: cs.surface,
        scrolledUnderElevation: 3,
      ),
      inputDecorationTheme: _inputDecorationTheme(
        cs,
        usePrimaryFloatingLabel: usePrimaryFloatingLabel,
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
              color: onPrimary,
            ),
            currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
          ),
          rangePickerTheme: RangePickerTheme(
            enabledCellsTextStyle: GoogleFonts.inter(fontSize: 16),
            selectedCellsTextStyle: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: .w600,
              color: onPrimaryContainer,
            ),
            currentDateTextStyle: GoogleFonts.inter(fontSize: 16),
            selectedEdgeCellTextStyle: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: .w600,
              color: onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
