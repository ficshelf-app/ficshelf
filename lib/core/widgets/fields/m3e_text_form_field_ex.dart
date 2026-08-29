import 'package:ficshelf/core/widgets/m3e_text_field_ex/m3e_text_fields.dart';
import 'package:material_3_expressive/components/text_fields/enums/m3e_text_field_variant.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// [Form] interoperable wrapper around [M3ETextFieldEx]: mirrors
/// [TextFormField]'s [validator] / [autofillHints] behavior on M3E chrome.
Widget _noopBuilder(FormFieldState<String> field) => const SizedBox.shrink();

class M3ETextFormFieldEx extends FormField<String> {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? supportingText;
  final Widget? leading;
  final Widget? trailing;
  final M3ETextFieldVariant variant;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final List<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TapRegionCallback? onTapOutside;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;

  const M3ETextFormFieldEx({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.supportingText,
    this.leading,
    this.trailing,
    this.variant = M3ETextFieldVariant.filled,
    this.obscureText = false,
    super.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
    super.initialValue,
    super.validator,
    super.autovalidateMode = AutovalidateMode.disabled,
    super.builder = _noopBuilder,
  }) : assert(
         controller == null || initialValue == null,
         'controller and initialValue are mutually exclusive',
       );

  @override
  FormFieldState<String> createState() => M3ETextFormFieldExState();
}

class M3ETextFormFieldExState extends FormFieldState<String> {
  @override
  M3ETextFormFieldEx get widget => super.widget as M3ETextFormFieldEx;

  TextEditingController? _controller;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_controller ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    final TextEditingController? c = widget.controller;
    if (c != null) {
      c.addListener(_handleControllerChanged);
    }
  }

  @override
  void didUpdateWidget(M3ETextFormFieldEx oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleControllerChanged);
      widget.controller?.addListener(_handleControllerChanged);
      final TextEditingController? c = widget.controller;
      if (c != null) {
        c.text = value ?? '';
        c.selection = TextSelection.collapsed(offset: c.text.length);
      }
    }
    if (widget.controller == null && oldWidget.controller != null) {
      _controller?.text = value ?? '';
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleControllerChanged);
    if (_controller != null && widget.controller == null) {
      _controller?.dispose();
    }
    super.dispose();
  }

  void _handleControllerChanged() {
    if (value != widget.controller?.text) {
      didChange(widget.controller?.text ?? '');
    }
  }

  @override
  void reset() {
    super.reset();
    final TextEditingController? c = widget.controller;
    if (c != null) {
      c.text = value ?? '';
      c.selection = TextSelection.collapsed(offset: c.text.length);
    } else {
      _controller?.text = value ?? '';
    }
  }

  @override
  void didChange(String? value) {
    super.didChange(value);
    final String newText = value ?? '';
    final TextEditingController? c = widget.controller;
    if (c != null) {
      // Only write back when the text actually differs: TextEditingController's
      // `text` setter resets the selection (collapsed(-1)) and composing region
      // even for same-text writes, which clobbers the cursor mid-typing and
      // makes the next character insert at position 0 (reversed input).
      if (c.text != newText) {
        c.text = newText;
      }
    } else {
      if (_controller?.text != newText) {
        _controller?.text = newText;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return M3ETextFieldEx(
      controller: _effectiveController,
      focusNode: widget.focusNode,
      label: widget.label,
      supportingText: widget.supportingText,
      errorText: errorText,
      leading: widget.leading,
      trailing: widget.trailing,
      variant: widget.variant,
      obscureText: widget.obscureText,
      enabled: super.widget.enabled,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      onChanged: (text) {
        didChange(text);
        widget.onChanged?.call(text);
      },
      onSubmitted: (text) {
        widget.onSubmitted?.call(text);
      },
      onTapOutside: widget.onTapOutside,
      maxLines: widget.maxLines,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
    );
  }
}
