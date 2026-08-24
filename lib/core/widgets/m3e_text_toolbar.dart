import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_ui/material_ui.dart';

/// A floating action row built on M3E chrome: buttons always show their icon
/// and label, and the action at [activeIndex] (when set) is emphasized with
/// primary tone. Buttons divide the toolbar width evenly.
class M3ETextToolbar extends StatelessWidget {
  final List<M3ETextToolbarAction> actions;
  final int? activeIndex;

  const M3ETextToolbar({super.key, required this.actions, this.activeIndex});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(M3EShapes.full),
      elevation: M3EElevation.level2,
      child: Padding(
        padding: const .all(4),
        child: Row(
          children: [
            for (final (index, action) in actions.indexed)
              Expanded(
                child: M3EButton(
                  onPressed: action.onPressed,
                  enabled: action.enabled,
                  size: M3EButtonSize.custom(height: 52, hPadding: 12, iconSize: 20, iconGap: 8),
                  style: .text,
                  decoration: action.isDestructive
                      ? M3EButtonDecoration(foregroundColor: WidgetStatePropertyAll(scheme.error))
                      : null,
                  child: Row(
                    mainAxisAlignment: .center,
                    children: [
                      if (action.icon != null) ...[
                        Icon(
                          action.icon,
                          size: 20,
                          color: index == activeIndex ? scheme.primary : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Text(
                        action.label,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: theme.typeScale.labelLarge.copyWith(
                          fontWeight: index == activeIndex ? .w700 : .w500,
                          color: index == activeIndex ? scheme.primary : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
