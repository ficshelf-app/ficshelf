import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ReadChapterFormField extends HookWidget {
  final int value;
  final int maxValue;
  final ValueChanged<int> onChanged;

  const ReadChapterFormField({
    super.key,
    required this.value,
    required this.maxValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final focusNode = useFocusNode();
    final localValue = useState(value);
    final debouncer = useMemoized(() => Debouncer(), []);

    useEffect(() {
      if (value != localValue.value) {
        localValue.value = value;
      }
      return null;
    }, [value]);

    useEffect(() {
      return () => debouncer.cancel();
    }, []);

    void updateChapter(int newValue) {
      if (newValue < 1 || newValue > maxValue) return;

      localValue.value = newValue;

      debouncer.debounce(
        duration: const Duration(milliseconds: 300),
        onDebounce: () {
          onChanged(newValue);
        },
      );
    }

    useEffect(() {
      void updateText() {
        if (focusNode.hasFocus) {
          if (controller.text != localValue.value.toString()) {
            controller.text = localValue.value.toString();
          }
        } else {
          controller.text = "Chapter ${localValue.value}";
        }
      }

      void onFocusChange() {
        updateText();
      }

      focusNode.addListener(onFocusChange);
      updateText();

      return () => focusNode.removeListener(onFocusChange);
    }, [localValue.value, focusNode]);

    return Container(
      height: 32,
      decoration: BoxDecoration(color: context.surfaceContainerHigh, borderRadius: .circular(100)),
      child: Row(
        mainAxisSize: .max,
        mainAxisAlignment: .spaceBetween,
        children: [
          Visibility(
            visible: localValue.value > 1,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: IconButton(
              icon: const Icon(Icons.remove, size: 18),
              padding: .zero,
              visualDensity: .compact,
              onPressed: () => updateChapter(localValue.value - 1),
            ).paddingStart(8),
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              focusNode: focusNode,
              textAlign: .center,
              style: context.bodyMedium,
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: .none,
                contentPadding: .zero,
              ),
              keyboardType: .number,
              onFieldSubmitted: (inputValue) {
                final val = int.tryParse(inputValue);
                if (val != null) {
                  localValue.value = val;
                  debouncer.cancel();
                  onChanged(val);
                } else {
                  if (focusNode.hasFocus) {
                    controller.text = localValue.value.toString();
                  } else {
                    controller.text = "Chapter ${localValue.value}";
                  }
                }
                focusNode.unfocus();
              },
            ),
          ),
          Visibility(
            visible: localValue.value < maxValue,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: IconButton(
              icon: const Icon(Icons.add, size: 18),
              padding: .zero,
              visualDensity: .compact,
              onPressed: () => updateChapter(localValue.value + 1),
            ).paddingEnd(8),
          ),
        ],
      ),
    );
  }
}
