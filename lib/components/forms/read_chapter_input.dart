import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ReadChapterInput extends HookWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const ReadChapterInput({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final focusNode = useFocusNode();
    final isFocused = useState(false);

    useEffect(() {
      void onFocusChange() {
        isFocused.value = focusNode.hasFocus;
        if (focusNode.hasFocus) {
          controller.text = value.toString();
        } else {
          controller.text = "Chapter $value";
        }
      }

      focusNode.addListener(onFocusChange);

      if (focusNode.hasFocus) {
        controller.text = value.toString();
      } else {
        controller.text = "Chapter $value";
      }

      return () => focusNode.removeListener(onFocusChange);
    }, [value, focusNode]);

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: context.surfaceContainerHigh,
        borderRadius: .circular(100),
      ),
      child: Row(
        mainAxisSize: .max,
        mainAxisAlignment: .spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.remove, size: 18),
            padding: .zero,
            visualDensity: .compact,
            onPressed: () {
              if (value > 0) {
                onChanged(value - 1);
              }
            },
          ).paddingStart(8),
          Expanded(
            child: TextFormField(
              controller: controller,
              focusNode: focusNode,
              textAlign: .center,
              style: context.bodyMedium,
              decoration: const InputDecoration(
                isDense: true,
                border: .none,
                contentPadding: .zero,
              ),
              keyboardType: .number,
              onFieldSubmitted: (inputValue) {
                final val = int.tryParse(inputValue);
                if (val != null) {
                  onChanged(val);
                } else {
                  if (focusNode.hasFocus) {
                    controller.text = value.toString();
                  } else {
                    controller.text = "Chapter $value";
                  }
                }
                focusNode.unfocus();
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 18),
            padding: .zero,
            visualDensity: .compact,
            onPressed: () {
              onChanged(value + 1);
            },
          ).paddingEnd(8),
        ],
      ),
    );
  }
}
