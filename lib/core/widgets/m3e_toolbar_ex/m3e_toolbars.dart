import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:material_3_expressive/components/icon_buttons/m3e_icon_buttons.dart';
import 'package:material_3_expressive/components/toolbars/enums/m3e_toolbar_enums.dart';
import 'package:material_3_expressive/components/toolbars/styles/m3e_toolbar_theme.dart';
import 'package:material_3_expressive/foundations/foundations.dart';
import 'package:material_ui/material_ui.dart';

/// A soft-fork of `M3EToolbar` (floating pill, chrome + tokens copied from the
/// package's toolbar module) whose actions always show their label text.
///
/// - [activeIcons] false (default): every action shows its icon **and** label
///   at all times.
/// - [activeIcons] true: the icon is rendered only for the selected action
///   (the remaining actions are label-only).
/// - [M3EToolbarExAction.color] tints an action's icon/label (and filled
///   background when active) for colored actions.
/// - [expandActions] true stretches each action to fill the pill width.
class M3EToolbarEx extends StatelessWidget {
  final List<M3EToolbarExItem> actions;
  final int? activeIndex;
  final ValueChanged<int?>? onActiveIndexChanged;
  final bool activeIcons;
  final bool expandActions;
  final double? elevation;
  final M3EToolbarVariant? variant;
  final M3EToolbarColorStyle colorStyle;
  final M3EToolbarSize size;
  final AlignmentGeometry alignment;
  final EdgeInsets? padding;
  final double maxWidth;

  const M3EToolbarEx({
    super.key,
    required this.actions,
    this.activeIndex,
    this.onActiveIndexChanged,
    this.activeIcons = false,
    this.expandActions = false,
    this.elevation,
    this.variant,
    this.colorStyle = M3EToolbarColorStyle.standard,
    this.size = M3EToolbarSize.medium,
    this.alignment = Alignment.center,
    this.padding,
    this.maxWidth = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    final M3EThemeData theme = M3ETheme.of(context);
    final M3EToolbarTheme toolbarTheme = theme.toolbarTheme;
    final M3EToolbarMetrics metrics = toolbarTheme.metricsFor(M3EToolbarPlacement.floating);
    final M3EToolbarColorStyle resolvedStyle = variant != null
        ? toolbarTheme.colorStyleFromVariant(variant!)
        : colorStyle;
    final M3EToolbarColors colors = toolbarTheme.colors(theme.colorScheme, resolvedStyle);
    final M3EIconButtonSize buttonSize = toolbarTheme.iconButtonSize(size);
    final Size target = theme.iconButtonTheme.target(buttonSize, M3EIconButtonWidth.defaultWidth);
    final Size visual = theme.iconButtonTheme.visual(buttonSize, M3EIconButtonWidth.defaultWidth);
    final double crossOptical = (target.height - visual.height) / 2;
    final EdgeInsets base = widgetPadding(toolbarTheme);
    final EdgeInsets innerPadding = EdgeInsets.fromLTRB(
      base.left + crossOptical,
      base.top,
      base.right + crossOptical,
      base.bottom,
    );

    Widget bar = Material(
      color: colors.container,
      elevation: elevation ?? metrics.elevation,
      shape: const StadiumBorder(),
      clipBehavior: .antiAlias,
      child: SizedBox(
        height: metrics.crossAxisSize,
        child: Padding(
          padding: innerPadding,
          child: M3ETheme(
            data: toolbarTheme.scopedTheme(theme, colors.content),
            child: _buildActionsRow(
              context,
              theme: theme,
              colors: colors,
              visual: visual,
              buttonSize: buttonSize,
            ),
          ),
        ),
      ),
    );
    if (alignment != Alignment.center) {
      bar = Align(alignment: alignment, child: bar);
    }
    if (maxWidth != double.infinity) {
      bar = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: bar,
      );
    }
    return bar;
  }

  EdgeInsets widgetPadding(M3EToolbarTheme toolbarTheme) =>
      padding ?? EdgeInsets.all(toolbarTheme.floatingPadding);

  Widget _buildActionsRow(
    BuildContext context, {
    required M3EThemeData theme,
    required M3EToolbarColors colors,
    required Size visual,
    required M3EIconButtonSize buttonSize,
  }) {
    final List<({int index, Widget widget})> entries = [];

    for (final (index, item) in actions.indexed) {
      final Widget w = item is M3EToolbarExAction
          ? _buildAction(
              context,
              item,
              index: index,
              theme: theme,
              colors: colors,
              visual: visual,
              buttonSize: buttonSize,
            )
          : item is M3EToolbarExWidget
          ? item.child
          : const SizedBox.shrink();
      entries.add((index: index, widget: w));
    }

    final double gap = activeIcons ? M3EToolbarIconButtonEx.actionGap : 4;

    if (expandActions) {
      return Row(
        children: [
          for (final (i, entry) in entries.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: entry.widget),
          ],
        ],
      );
    }
    return Row(
      mainAxisSize: .min,
      children: [
        for (final (i, entry) in entries.indexed) ...[
          if (i > 0) SizedBox(width: gap),
          entry.widget,
        ],
      ],
    );
  }

  Widget _buildAction(
    BuildContext context,
    M3EToolbarExAction action, {
    required int index,
    required M3EThemeData theme,
    required M3EToolbarColors colors,
    required Size visual,
    required M3EIconButtonSize buttonSize,
  }) {
    final bool isActive = action.active || index == activeIndex;
    final bool showIcon = !activeIcons || isActive;
    final String? label = action.label;
    final Color? accent = action.color;
    final Color? onAccent = accent != null ? _onColorForAccent(context, accent) : null;
    final Color foreground = accent != null
        ? (isActive ? onAccent! : accent)
        : isActive
        ? context.onPrimary
        : colors.content;
    final TextStyle labelStyle = theme.typeScale.labelLarge.copyWith(
      fontWeight: FontWeight.w600,
      color: foreground,
    );
    final double labelWidth = label == null || label.isEmpty
        ? 0
        : _measureLabelWidth(context, label, labelStyle, MediaQuery.textScalerOf(context));
    final double hPad = showIcon ? 0 : 16;
    final double width =
        (showIcon ? visual.width + M3EToolbarIconButtonEx.labelGap + labelWidth : labelWidth) +
        hPad;

    final M3EIconButtonVariant variant = isActive && accent == null
        ? M3EIconButtonVariant.filled
        : M3EIconButtonVariant.standard;
    final M3EIconButtonDecoration? decoration = accent != null
        ? M3EIconButtonDecoration(
            backgroundColor: isActive ? WidgetStatePropertyAll(accent) : null,
            foregroundColor: WidgetStatePropertyAll(foreground),
          )
        : action.isDestructive
        ? M3EIconButtonDecoration(foregroundColor: WidgetStatePropertyAll(theme.colorScheme.error))
        : null;

    final Widget inline = Row(
      mainAxisSize: .min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showIcon)
          Icon(action.icon, size: theme.iconButtonTheme.iconSize(buttonSize) - 4),
        if (showIcon && labelWidth > 0)
          const SizedBox(width: M3EToolbarIconButtonEx.labelGap),
        if (labelWidth > 0)
          Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: labelStyle),
      ],
    );

    return M3EIconButton(
      icon: inline,
      onPressed: action.enabled
          ? (onActiveIndexChanged != null
                ? () {
                    onActiveIndexChanged!(isActive ? null : index);
                    action.onPressed();
                  }
                : action.onPressed)
          : null,
      tooltip: action.tooltip ?? label,
      semanticLabel: action.semanticLabel,
      shape: .round,
      variant: variant,
      size: buttonSize,
      visualSize: Size(width, visual.height),
      decoration: decoration,
    );
  }

  Color? _onColorForAccent(BuildContext context, Color accent) {
    if (accent == context.tertiary) return context.onTertiary;
    if (accent == context.primary) return context.onPrimary;
    if (accent == context.secondary) return context.onSecondary;
    if (accent == context.error) return context.onError;
    return ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }

  double _measureLabelWidth(
    BuildContext context,
    String label,
    TextStyle style,
    TextScaler scaler,
  ) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout();
    return tp.width;
  }
}

sealed class M3EToolbarExItem {
  const M3EToolbarExItem();
}

class M3EToolbarExAction extends M3EToolbarExItem {
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final String? semanticLabel;
  final bool enabled;
  final String? label;
  final bool isDestructive;
  final bool active;
  final Color? color;

  const M3EToolbarExAction({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.semanticLabel,
    this.enabled = true,
    this.label,
    this.isDestructive = false,
    this.active = false,
    this.color,
  });
}

class M3EToolbarExWidget extends M3EToolbarExItem {
  final Widget child;
  final String? semanticLabel;

  const M3EToolbarExWidget({required this.child, this.semanticLabel});
}

/// Shared measurements used by the toolbar action button.
abstract class M3EToolbarIconButtonEx {
  /// Gap between the icon and label inside an expanded action.
  static const double labelGap = 6;

  /// Gap between two adjacent toolbar actions.
  static const double actionGap = 8;
}
