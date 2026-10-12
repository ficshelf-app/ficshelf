import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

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
}
