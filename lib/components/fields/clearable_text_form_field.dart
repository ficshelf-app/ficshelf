import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class ClearableTextFormField extends HookWidget {
  final TextEditingController controller;
  final String labelText;
  final String? helperText;
  final bool required;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final void Function()? onClear;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final int? maxLines;
  final bool enabled;
  final Widget? keyAction;
  final Widget? prefixIcon;
  final TextStyle? textStyle;
  final int? maxLength;

  const ClearableTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.focusNode,
    this.helperText,
    this.required = false,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
    this.enabled = true,
    this.onClear,
    this.onChanged,
    this.keyAction,
    this.prefixIcon,
    this.textStyle,
    this.maxLength,
  });

  @override
  Widget build(BuildContext context) {
    final isNotEmpty = useState(controller.text.isNotEmpty);

    useEffect(() {
      void listener() {
        if (context.mounted) {
          isNotEmpty.value = controller.text.isNotEmpty;
        }
      }

      controller.addListener(listener);
      return () => controller.removeListener(listener);
    }, [controller]);

    final effectiveFocusNode = focusNode ?? useFocusNode();

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        CustomInputWrapper(
          focusNode: effectiveFocusNode,
          child: TextFormField(
            controller: controller,
            focusNode: effectiveFocusNode,
            decoration: InputDecoration(
              prefixIcon: prefixIcon,
              label: Text.rich(
                TextSpan(
                  text: labelText,
                  style: effectiveFocusNode.hasFocus || isNotEmpty.value
                      ? context.theme.inputDecorationTheme.floatingLabelStyle
                      : context.theme.inputDecorationTheme.labelStyle,
                  children: !required
                      ? null
                      : [
                          TextSpan(
                            text: "*",
                            style:
                                (effectiveFocusNode.hasFocus || isNotEmpty.value
                                        ? context.theme.inputDecorationTheme.floatingLabelStyle
                                        : context.theme.inputDecorationTheme.labelStyle)
                                    ?.copyWith(color: context.error),
                          ),
                        ],
                ),
              ),
              suffixIcon: Row(
                mainAxisSize: .min,
                children: [
                  if (isNotEmpty.value)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        controller.clear();
                        onClear?.call();
                      },
                    ),
                  if (keyAction != null) keyAction!.paddingOnly(right: 8.0),
                ],
              ),
              counter: nil,
            ),
            style: textStyle,
            onChanged: onChanged,
            validator: validator,
            maxLength: maxLength,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            readOnly: readOnly,
            onTap: onTap,
            maxLines: maxLines,
            enabled: enabled,
          ),
        ),
        if (helperText != null)
          Text(
            helperText!,
            style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
          ).paddingOnly(top: 6, left: 16),
      ],
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: ClearableTextFormField)
Widget buildClearableTextFormFieldUseCase(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(16.0),
    child: HookBuilder(
      builder: (context) {
        final controller = useTextEditingController(text: 'Initial text');
        return ClearableTextFormField(
          controller: controller,
          labelText: 'Search Field',
          helperText: 'Type to see the clear button',
        );
      },
    ),
  );
}

