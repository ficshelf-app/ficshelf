import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/is_web_desktop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/core/widgets/custom_input_wrapper.dart';

class ReadChapterFormField extends HookWidget {
  final int value;
  final int maxValue;
  final bool compact;
  final ValueChanged<int> onChanged;

  const ReadChapterFormField({
    super.key,
    required this.value,
    required this.maxValue,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final focusNode = useFocusNode();
    useListenable(focusNode);

    final localValue = useState(value);
    final debounceTimer = useRef<Timer?>(null);

    useEffect(() {
      if (focusNode.hasFocus) {
        controller.text = localValue.value.toString();
        controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.text.length);
      } else {
        controller.text = "Chapter ${localValue.value}";
      }
      return null;
    }, [localValue.value, focusNode.hasFocus]);

    useEffect(() {
      if (value != localValue.value) {
        localValue.value = value;
      }
      return null;
    }, [value]);

    useEffect(() {
      return () => debounceTimer.value?.cancel();
    }, []);

    void updateChapter(int newValue) {
      final clampedValue = newValue.clamp(1, maxValue);
      if (clampedValue == localValue.value) return;

      localValue.value = clampedValue;

      debounceTimer.value?.cancel();
      debounceTimer.value = Timer(const Duration(milliseconds: 300), () {
        if (context.mounted) onChanged(clampedValue);
      });
    }

    void submitValue(String? text) {
      if (text == null) return;

      final newValue = int.tryParse(text);
      if (newValue != null) {
        updateChapter(newValue);
      } else {
        // Reset text on invalid input
        controller.text = focusNode.hasFocus
            ? localValue.value.toString()
            : "Chapter ${localValue.value}";
      }

      if (focusNode.hasFocus) {
        focusNode.unfocus();
      }
    }

    return ConstrainedBox(
      constraints: compact ? const BoxConstraints(maxHeight: 32) : const BoxConstraints(),
      child: CustomInputWrapper(
        focusNode: focusNode,
        child: InputDecorator(
          isFocused: focusNode.hasFocus,
          decoration: const InputDecoration(
            contentPadding: .zero,
            isDense: true,
            visualDensity: .compact,
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 18),
                onPressed: localValue.value > 1 ? () => updateChapter(localValue.value - 1) : null,
                padding: .zero,
                constraints: kIsWebDesktop ? null : const BoxConstraints(),
                visualDensity: .compact,
              ).paddingStart(4),
              TapRegion(
                onTapOutside: (_) {
                  if (focusNode.hasFocus) focusNode.unfocus();
                },
                child: TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  textAlign: .center,
                  style: context.bodyMedium,
                  keyboardType: .number,
                  decoration: InputDecoration(
                    isDense: true,
                    isCollapsed: true,
                    visualDensity: .compact,
                    border: .none,
                    enabledBorder: .none,
                    focusedBorder: .none,
                    contentPadding: compact ? .zero : const .symmetric(vertical: 14),
                    filled: false,
                  ),
                  onFieldSubmitted: submitValue,
                ),
              ).expanded(),
              IconButton(
                icon: const Icon(Icons.add, size: 18),
                onPressed: localValue.value < maxValue
                    ? () => updateChapter(localValue.value + 1)
                    : null,
                padding: .zero,
                constraints: kIsWebDesktop ? null : const BoxConstraints(),
                visualDensity: .compact,
              ).paddingEnd(4),
            ],
          ),
        ),
      ),
    );
  }
}
