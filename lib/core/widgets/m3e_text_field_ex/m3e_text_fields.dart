import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:material_3_expressive/foundations/foundations.dart';
import 'package:material_3_expressive/components/text_fields/styles/m3e_text_field_theme.dart';
import 'package:material_3_expressive/components/text_fields/enums/m3e_text_field_variant.dart';

/// A Material 3 Expressive text field.
///
/// Supports the filled and outlined variants, a floating label, leading and
/// trailing widgets, supporting text and an error state. The label floats on
/// focus or when the field holds text, and the active indicator/outline and
/// label recolor to reflect focus and error states.
class M3ETextFieldEx extends StatefulWidget {
  /// M3ETextFieldEx.
  const M3ETextFieldEx({
    this.controller,
    this.focusNode,
    this.label,
    this.supportingText,
    this.errorText,
    this.leading,
    this.trailing,
    this.variant = M3ETextFieldVariant.filled,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
    this.maxLines = 1,
    this.autofillHints,
    this.readOnly = false,
    this.onTap,
    this.content,
    this.alwaysFloating = false,
    super.key,
  });

  /// controller.

  final TextEditingController? controller;

  /// focusNode.
  final FocusNode? focusNode;

  /// label.
  final String? label;

  /// supportingText.
  final String? supportingText;

  /// errorText.
  final String? errorText;

  /// leading.
  final Widget? leading;

  /// trailing.
  final Widget? trailing;

  /// variant.
  final M3ETextFieldVariant variant;

  /// obscureText.
  final bool obscureText;

  /// enabled.
  final bool enabled;

  /// keyboardType.
  final TextInputType? keyboardType;

  /// textInputAction.
  final TextInputAction? textInputAction;

  /// inputFormatters.
  final List<TextInputFormatter>? inputFormatters;

  /// onChanged.
  final ValueChanged<String>? onChanged;

  /// onSubmitted.
  final ValueChanged<String>? onSubmitted;

  /// onTapOutside.
  final TapRegionCallback? onTapOutside;

  /// maxLines.
  final int maxLines;

  /// autofillHints.

  final List<String>? autofillHints;

  /// readOnly.

  final bool readOnly;

  /// onTap.

  final VoidCallback? onTap;

  /// content.

  final Widget? content;

  /// alwaysFloating.

  final bool alwaysFloating;

  /// The hasError.

  bool get hasError => errorText != null;

  @override
  State<M3ETextFieldEx> createState() => _M3ETextFieldExState();
}

class _M3ETextFieldExState extends State<M3ETextFieldEx> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _controller.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _controller.removeListener(_handleTextChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleFocusChange() => setState(() => _focused = _focusNode.hasFocus);

  void _handleTextChange() {
    widget.onChanged?.call(_controller.text);
    setState(() {});
  }

  bool get _floating => _focused || _controller.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    return M3EComponentTheme(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[_buildContainer(theme), _buildSupporting(theme)],
      ),
    );
  }

  Widget _buildContainer(M3EThemeData theme) {
    final scheme = theme.colorScheme;
    final textFieldTheme = theme.textFieldTheme;
    final accent = textFieldTheme.accentColor(
      scheme,
      enabled: widget.enabled,
      hasError: widget.hasError,
    );
    final outlined = widget.variant == M3ETextFieldVariant.outlined;

    return TapRegion(
      enabled: widget.enabled,
      onTapOutside: widget.onTapOutside ?? M3EFocus.tapOutsideHandler(_focusNode),
      child: GestureDetector(
        onTap: () {
          widget.onTap?.call();
          if (!widget.readOnly) _focusNode.requestFocus();
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: M3EMotion.short3,
          curve: M3EMotion.standard,
          padding: textFieldTheme.horizontalPadding,
          constraints: BoxConstraints(minHeight: textFieldTheme.minHeight),
          decoration: textFieldTheme.backgroundDecoration(scheme, outlined: outlined),
          // Painted over the container so the focused stroke does not inset
          // layout and grow the field.
          foregroundDecoration: textFieldTheme.borderDecoration(
            scheme,
            accent: accent,
            outlined: outlined,
            focused: _focused,
            hasError: widget.hasError,
          ),
          child: Row(children: _buildRowChildren(theme, scheme, accent)),
        ),
      ),
    );
  }

  List<Widget> _buildRowChildren(M3EThemeData theme, M3EColorScheme scheme, Color accent) {
    final textFieldTheme = theme.textFieldTheme;
    return <Widget>[
      if (widget.leading != null) ...<Widget>[
        IconTheme.merge(
          data: IconThemeData(color: scheme.onSurfaceVariant, size: textFieldTheme.iconSize),
          child: widget.leading!,
        ),
        SizedBox(width: textFieldTheme.iconGap),
      ],
      Expanded(child: _buildField(theme, scheme, accent)),
    ];
  }

  Widget _buildField(M3EThemeData theme, M3EColorScheme scheme, Color accent) {
    final textFieldTheme = theme.textFieldTheme;
    final TextStyle inputStyle = theme.typeScale.bodyLarge.copyWith(color: scheme.onSurface);
    final Widget editable = _buildEditableText(
      theme: theme,
      scheme: scheme,
      accent: accent,
      inputStyle: inputStyle,
    );

    // Trailing sits on the input line itself, so trailing actions (add,
    // visibility toggles) stay inline with the editable text.
    final Widget line = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Expanded(child: editable),
        if (widget.trailing != null) ...<Widget>[
          SizedBox(width: textFieldTheme.iconGap),
          IconTheme.merge(
            data: IconThemeData(
              color: widget.hasError ? scheme.error : scheme.onSurfaceVariant,
              size: textFieldTheme.iconSize,
            ),
            child: widget.trailing!,
          ),
        ],
      ],
    );

    if (widget.label == null) {
      return _contentBox(
        textFieldTheme,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[line, if (widget.content != null) widget.content!],
        ),
      );
    }

    final bool labelFloating = _floating || widget.alwaysFloating;
    final TextStyle labelStyle = labelFloating
        ? theme.typeScale.bodySmall.copyWith(color: accent)
        : theme.typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant);
    // The slot is reserved in both states, so only the label moves on focus.
    final double labelSlot = textFieldTheme.labelSlotHeight(theme.typeScale);

    // The label overlay spans just the label slot + input line, so at rest it
    // settles onto the input line custom content never overlaps it.
    return _contentBox(
      textFieldTheme,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(height: labelSlot),
                  line,
                ],
              ),
              // Rests on the input line and floats up into the slot.
              Positioned.fill(
                child: AnimatedAlign(
                  duration: M3EMotion.short3,
                  curve: M3EMotion.standard,
                  alignment: labelFloating
                      ? AlignmentDirectional.topStart
                      : AlignmentDirectional.centerStart,
                  child: AnimatedDefaultTextStyle(
                    duration: M3EMotion.short3,
                    curve: M3EMotion.standard,
                    style: labelStyle,
                    child: Text(widget.label!),
                  ),
                ),
              ),
            ],
          ),
          if (widget.content != null) widget.content!,
        ],
      ),
    );
  }

  /// Sizes to the label + input, growing with multi-line values.
  Widget _contentBox(M3ETextFieldTheme textFieldTheme, {required Widget child}) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: textFieldTheme.contentHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: textFieldTheme.contentVerticalPadding),
        child: child,
      ),
    );
  }

  Widget _buildEditableText({
    required M3EThemeData theme,
    required M3EColorScheme scheme,
    required Color accent,
    required TextStyle inputStyle,
  }) {
    final Widget editable = EditableText(
      controller: _controller,
      focusNode: _focusNode,
      readOnly: widget.readOnly || !widget.enabled,
      obscureText: widget.obscureText,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      onTapOutside: (_) {},
      style: inputStyle,
      cursorColor: accent,
      backgroundCursorColor: scheme.outlineVariant,
      selectionColor: scheme.primary.withValues(alpha: theme.textFieldTheme.selectionOpacity),
    );
    return widget.readOnly ? IgnorePointer(child: editable) : editable;
  }

  Widget _buildSupporting(M3EThemeData theme) {
    final scheme = theme.colorScheme;
    final String? text = widget.errorText ?? widget.supportingText;
    if (text == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: theme.textFieldTheme.supportingTextPadding,
      child: Text(
        text,
        style: theme.typeScale.bodySmall.copyWith(
          color: widget.hasError ? scheme.error : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
