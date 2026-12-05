import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class Themes {
  static const seedColor = Color(0xFF00306B);

  // screenOffset is set to 0 because FicShelf slots already manage their own
  // outer padding and placement. syncWghtToWeight stays off: a synced wght
  // variation would override every copyWith(fontWeight:).
  static final M3EThemeData m3e = M3EThemeData.light(seedColor: seedColor).copyWith(
    fontFamily: 'RobotoFlex',
    variableFont: const M3EVariableFontConfig(syncWghtToWeight: false),
    toolbarTheme: const M3EToolbarTheme(screenOffset: 0, containerSize: 60, floatingPadding: 6),
    navigationRailTheme: const M3ENavigationRailTheme(
      collapsedHorizontalPadding: 10,
      itemExpandedHeight: 48,
      expandedIndicatorHeight: 48,
      expandedIndicatorRadius: AppRadius.xl,
      expandedItemGap: AppSpacing.xs,
      expandedItemInset: AppSpacing.md,
      indicatorLeading: AppSpacing.md,
      indicatorTrailing: AppSpacing.md,
      indicatorFillsWidth: true,
      topSpace: AppSpacing.md,
    ),
  );
}
