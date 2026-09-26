import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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

    final scheme = M3ETheme.of(context).colorScheme;

    return Container(
      height: compact ? 32 : 40,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(M3EShapes.full),
      ),
      child: Row(
        children: [
          M3EIconButton(
            icon: const Icon(M3EIcons.remove_rounded, size: 18),
            onPressed: localValue.value > 1 ? () => updateChapter(localValue.value - 1) : null,
            // Transparent, not the package's `filled` default: the +/- pair
            // flanks a pill-shaped field, so filled circles read as heavy
            // blobs. This was a plain `IconButton` (filled: false) pre-M3E.
            variant: .standard,
            size: compact ? M3EIconButtonSize.xs : M3EIconButtonSize.sm,
          ).paddingOnly(left: 2),
          TapRegion(
            onTapOutside: (_) {
              if (focusNode.hasFocus) focusNode.unfocus();
            },
            child: TextFormField(
              controller: controller,
              focusNode: focusNode,
              textAlign: .center,
              style: M3ETheme.of(context).typeScale.bodyMedium,
              keyboardType: .number,
              decoration: const InputDecoration(
                isDense: true,
                isCollapsed: true,
                visualDensity: .compact,
                border: .none,
                enabledBorder: .none,
                focusedBorder: .none,
                contentPadding: .symmetric(vertical: 14),
                filled: false,
                fillColor: Colors.transparent,
              ),
              onFieldSubmitted: submitValue,
            ),
          ).expanded(),
          M3EIconButton(
            icon: const Icon(M3EIcons.add_rounded, size: 18),
            onPressed: localValue.value < maxValue
                ? () => updateChapter(localValue.value + 1)
                : null,
            // See the note on the decrement button above.
            variant: .standard,
            size: compact ? M3EIconButtonSize.xs : M3EIconButtonSize.sm,
          ).paddingOnly(right: 2),
        ],
      ),
    );
  }
}
