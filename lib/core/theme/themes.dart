import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/material.dart' as legacy;

class Themes {
  static const seedColor = Color(0xFF00306B);

  // M3EToolbar container size matches [AppChrome.toolbarHeight] (64dp).
  // screenOffset is set to 0 because FicShelf slots already manage their own
  // outer padding and placement.
  static final M3EThemeData m3e = M3EThemeData.light(seedColor: seedColor).copyWith(
    toolbarTheme: const M3EToolbarTheme(containerSize: AppChrome.toolbarHeight, screenOffset: 0),
    navigationRailTheme: const M3ENavigationRailTheme(
      itemExpandedHeight: 48,
      expandedIndicatorHeight: 48,
      expandedIndicatorRadius: 24,
      expandedItemGap: AppSpacing.xs,
      expandedItemInset: AppSpacing.md,
      indicatorLeading: AppSpacing.md,
      indicatorTrailing: AppSpacing.md,
      indicatorFillsWidth: true,
      topSpace: AppSpacing.md,
    ),
  );

  static ThemeData get light => _buildTheme(m3e);
  static ThemeData get dark => _buildTheme(m3e.deriveDarkTemplate());

  static ThemeData _buildTheme(M3EThemeData data) => data.toThemeData().copyWith(
    inputDecorationTheme: _inputDecorationTheme(data.colorScheme),
    appBarTheme: const AppBarTheme(
      toolbarHeight: 76,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
  );

  static InputDecorationTheme _inputDecorationTheme(M3EColorScheme colorScheme) {
    return InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerHigh,
      contentPadding: const .symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: .circular(12), borderSide: BorderSide.none),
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
    );
  }

  /// Flutter-material theme for widgets that read `Theme.of` from the classic
  /// `flutter/material` library (awesome_extensions' `context.surface`,
  /// third-party `flutter/material`-based packages). material_ui's ThemeData
  /// is a separate type, so those readers fall back to `ThemeData.fallback()`
  /// (light) unless a classic `Theme` ancestor is installed explicitly.
  static legacy.ThemeData legacyTheme(Brightness brightness) {
    return legacy.ThemeData(
      useMaterial3: true,
      colorScheme: legacy.ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness),
      inputDecorationTheme: legacy.InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.dark
            ? const legacy.Color(0xFF1D1B20)
            : const legacy.Color(0xFFE7E0EC),
        contentPadding: const legacy.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: legacy.OutlineInputBorder(
          borderRadius: legacy.BorderRadius.circular(12),
          borderSide: legacy.BorderSide.none,
        ),
      ),
    );
  }
}
