import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_ui/material_ui.dart';

/// A floating action row built on M3E chrome: text is always visible, and the
/// selected [M3ETextToolbarAction] (when [activeIndex] is set) also shows its
/// icon. [activeIndex] of null degrades to plain text buttons.
class M3ETextToolbar extends StatelessWidget {
  final List<M3ETextToolbarAction> actions;
  final int? activeIndex;

  const M3ETextToolbar({super.key, required this.actions, this.activeIndex});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(M3EShapes.full),
      elevation: M3EElevation.level2,
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final (index, action) in actions.indexed)
            M3EButton(
              onPressed: action.onPressed,
              enabled: action.enabled,
              size: M3EButtonSize.custom(height: 44),
              style: .text,
              decoration: action.isDestructive
                  ? M3EButtonDecoration(foregroundColor: WidgetStatePropertyAll(scheme.error))
                  : null,
              child: Row(
                mainAxisSize: .min,
                children: [
                  if (index == activeIndex && action.icon != null) ...[
                    Icon(action.icon, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Text(
                    action.label,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: M3ETheme.of(context).typeScale.labelLarge,
                  ),
                ],
              ),
            ).paddingOnly(left: 4, right: 4),
        ],
      ),
    );
  }
}

class M3ETextToolbarAction {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool enabled;
  final bool isDestructive;

  const M3ETextToolbarAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.enabled = true,
    this.isDestructive = false,
  });
}
