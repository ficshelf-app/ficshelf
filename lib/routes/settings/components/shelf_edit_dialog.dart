import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

class ShelfEditDialog extends HookWidget {
  final Shelf? shelf;

  const ShelfEditDialog({super.key, this.shelf});

  @override
  Widget build(BuildContext context) {
    final nameController = useTextEditingController(text: shelf?.name);
    final descriptionController = useTextEditingController(text: shelf?.description);
    final selectedColor = useState<String?>(shelf?.color);
    final selectedIcon = useState<String?>(shelf?.icon);
    final formKey = useMemoized(() => GlobalKey<FormState>());

    final colors = ShelfColors.shelfColors.keys.toList();
    final icons = ShelfIcons.icons.keys.toList();

    return CustomDialog(
      icon: shelf == null ? Icons.add_circle_outline_rounded : Icons.edit_rounded,
      title: shelf == null ? 'Add Shelf' : 'Edit Shelf',
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            ClearableTextFormField(
              controller: nameController,
              labelText: 'Name',
              helperText: 'e.g., Favorites, To Read Later',
              required: true,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            ClearableTextFormField(
              controller: descriptionController,
              labelText: 'Description (Optional)',
              helperText: 'What kind of fics go here?',
              maxLines: 1,
            ),
            const SizedBox(height: 24),
            Text('Icon', style: context.textTheme.titleSmall),
            const SizedBox(height: 8),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: context.outline.withValues(alpha: 0.2)),
                borderRadius: .circular(8),
              ),
              child: GridView.builder(
                padding: const .all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: icons.length,
                itemBuilder: (context, index) {
                  final iconName = icons[index];
                  final iconData = ShelfIcons.icons[iconName]!;
                  final isSelected = selectedIcon.value == iconName;

                  return InkWell(
                    onTap: () => selectedIcon.value = iconName,
                    borderRadius: .circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? context.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: .circular(8),
                        border: isSelected ? Border.all(color: context.primary, width: 2) : null,
                      ),
                      child: Icon(
                        iconData,
                        color: isSelected ? context.primary : context.onSurfaceVariant,
                        size: 24,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text('Shelf Color', style: context.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: colors.map((colorName) {
                final color = ShelfColors.parseColor(colorName);
                final isSelected = selectedColor.value == colorName;

                return GestureDetector(
                  onTap: () => selectedColor.value = colorName,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: .circle,
                      border: isSelected
                          ? Border.all(color: context.colorScheme.primary, width: 3)
                          : null,
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: ThemeData.estimateBrightnessForColor(color!) == .dark
                                ? Colors.white
                                : Colors.black,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      primaryActionLabel: shelf == null ? 'Create Shelf' : 'Save Changes',
      primaryActionIcon: shelf == null ? Icons.add_rounded : Icons.save_rounded,
      onPrimaryAction: () {
        if (formKey.currentState!.validate()) {
          Navigator.pop(context, {
            'name': nameController.text,
            'description': descriptionController.text.isEmpty ? null : descriptionController.text,
            'icon': selectedIcon.value,
            'color': selectedColor.value,
          });
        }
      },
      onSecondaryAction: () => Navigator.pop(context),
    );
  }
}
