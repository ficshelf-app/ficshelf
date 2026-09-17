import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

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
  final Widget? prefixIcon;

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
    this.prefixIcon,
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

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        M3ETextFormField(
          controller: controller,
          focusNode: focusNode,
          label: required ? '$labelText *' : labelText,
          supportingText: helperText,
          leading: prefixIcon,
          // Inline tap target sized to the input line. IconButton (default or
          // compact) enforces a >=32px min height inside the row, inflating
          // the field past its 56px minHeight; this keeps the field at its
          // regular height.
          trailing: isNotEmpty.value
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: InkWell(
                    onTap: () {
                      controller.clear();
                      onClear?.call();
                    },
                    borderRadius: .circular(12),
                    child: const Icon(Icons.clear, size: 18),
                  ),
                )
              : null,
          validator: validator,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines ?? 1,
          enabled: enabled,
        ),
      ],
    );
  }
}
