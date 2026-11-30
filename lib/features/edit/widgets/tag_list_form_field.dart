import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TagListFormField extends HookWidget {
  const new({
    required this.inputController,
    required this.onChanged,
    required this.labelText,
    required this.initialTags,
    this.noun = 'tag',
    super.key,
  });
  final String noun;
  final TextEditingController inputController;
  final ValueChanged<List<String>> onChanged;
  final List<String> initialTags;
  final String? labelText;

  @override
  Widget build(BuildContext context) {
    final tags = useState<List<String>>(initialTags);

    void addTag(String raw) {
      final newTags = mergeTags(tags.value, raw);
      inputController.clear();
      if (newTags.length == tags.value.length) {
        if (raw.replaceAll(',', '').trim().isNotEmpty) {
          AppNotifications.showInfo(context, '${noun.capitalize} already added');
        }
        return;
      }
      tags.value = newTags;
      onChanged(newTags);
    }

    void removeTag(String tag) {
      final newTags = tags.value.where((t) => t != tag).toList();
      tags.value = newTags;
      onChanged(newTags);
    }

    useEffect(() {
      tags.value = initialTags;
      return null;
    }, [initialTags]);

    final focusNode = useFocusNode();
    useEffect(() {
      void commitOnBlur() {
        if (!focusNode.hasFocus) addTag(inputController.text);
      }

      focusNode.addListener(commitOnBlur);
      return () => focusNode.removeListener(commitOnBlur);
    }, [focusNode, inputController]);
    useListenable(focusNode);
    useListenable(inputController);

    final hasInput = inputController.text.trim().isNotEmpty;
    final hasTags = tags.value.isNotEmpty;

    return M3ETextField(
      controller: inputController,
      focusNode: focusNode,
      label: labelText,
      placeholder: hasTags ? 'Add another $noun...' : null,
      iconAlignment: .firstLine,
      onSubmitted: addTag,
      onChanged: (text) {
        if (text.contains(',')) {
          addTag(text);
        }
      },
      trailing: M3EIconButton(
        icon: const Icon(M3EIcons.add_rounded),
        tooltip: 'Add $noun',
        variant: .standard,
        size: M3EIconButtonSize.xs,
        onPressed: hasInput ? () => addTag(inputController.text) : null,
      ),
      content: hasTags
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
              child: M3EChipGroup(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final tag in tags.value)
                      M3EChip(type: .input, label: tag, onDeleted: () => removeTag(tag)),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
