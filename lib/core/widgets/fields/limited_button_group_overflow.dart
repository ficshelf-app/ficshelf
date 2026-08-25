import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_3_expressive/components/buttons/components/m3e_overflow_strategy.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/components/toggle_button_group/models/m3e_button_group_action.dart';
import 'package:material_ui/material_ui.dart';

/// Limits a [M3EButtonGroup] to at most [limit] visible actions; the rest go
/// through a tappable overflow trigger into a bottom-sheet menu.
///
/// Callers give the first [limit] actions a width of
/// `(available - [triggerExtent] - gaps) / limit` so exactly [limit] items fit
/// and the remainder always overflows into the menu.
class LimitedButtonGroupOverflow extends M3EOverflowStrategy {
  final int limit;

  /// Best-effort currently selected index (from the caller); the package only
  /// forwards the selection when the chosen action is one of the hidden ones.
  final int? selectedIndexHint;

  /// Width reserved for the overflow trigger (icon + padding).
  static const double triggerWidth = 40;

  const LimitedButtonGroupOverflow({this.limit = 3, this.selectedIndexHint});

  @override
  String get id => 'limited-$limit';

  @override
  double? get triggerExtent => triggerWidth;

  @override
  Widget buildLayout({
    required BuildContext context,
    required List<M3EButtonGroupAction> actions,
    required int visibleCount,
    required double spacing,
    required Axis direction,
    required M3EButtonStyle style,
    required M3EButtonSize size,
    required M3EToggleButtonDecoration? decoration,
    required bool connected,
    required bool isRtl,
    required Widget Function(int index, {required bool isFirst, required bool isLast}) buildButton,
  }) {
    final count = actions.length < limit ? actions.length : limit;
    final children = M3EOverflowStrategy.buildVisibleButtons(
      count: count.clamp(0, limit),
      isRtl: isRtl,
      buildButton: buildButton,
    );
    return M3EOverflowStrategy.axisFlex(children, direction);
  }

  @override
  Widget buildOverflowTrigger({
    required BuildContext context,
    required int hiddenCount,
    required M3EButtonStyle style,
    required M3EButtonSize size,
    required M3EToggleButtonDecoration? decoration,
    required bool connected,
    required bool isFirst,
    required bool isLast,
    required VoidCallback onPressed,
    required bool checked,
  }) {
    return SizedBox(
      width: triggerWidth,
      height: size.height ?? 40,
      child: M3EButton(
        onPressed: onPressed,
        style: checked ? style : .text,
        size: size,
        child: Center(
          child: Icon(
            M3EIcons.more_vert,
            size: (size.iconSize ?? 20) - 2,
            color: checked ? null : M3ETheme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  @override
  Future<int?> showOverflowMenu({
    required BuildContext context,
    required List<M3EButtonGroupAction> actions,
    required int firstHiddenIndex,
    required int? selectedIndex,
  }) {
    final effectiveSelected = selectedIndex ?? selectedIndexHint;

    return M3EBottomSheet.show<int>(
      context,
      builder: (sheetContext) {
        final sheetTheme = M3ETheme.of(sheetContext);
        final sheetScheme = sheetTheme.colorScheme;

        return M3ESurface(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 4, 12),
                child: Text(
                  'Select Option',
                  style: sheetTheme.typeScale.headlineSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: sheetScheme.onSurface,
                  ),
                ),
              ),
              M3ECardList(
                itemCount: actions.length,
                gap: 2,
                margin: const .symmetric(horizontal: 16),
                padding: const .symmetric(horizontal: 16, vertical: 16),
                onTap: (index) => Navigator.pop(sheetContext, index),
                itemBuilder: (context, index) {
                  final action = actions[index];
                  final isSelected = effectiveSelected == index;
                  final label = (action.label as Text?)?.data ?? 'Option';
                  return Row(
                    children: [
                      Text(
                        label,
                        style: sheetTheme.typeScale.bodyMedium.copyWith(
                          color: isSelected ? sheetScheme.primary : sheetScheme.onSurface,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ).expanded(),
                      if (isSelected)
                        Icon(M3EIcons.check_rounded, size: 18, color: sheetScheme.primary),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  void onItemSelected(int index) {}
}
