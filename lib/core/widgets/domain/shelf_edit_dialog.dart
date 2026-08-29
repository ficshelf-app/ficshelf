import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

enum ShelfEditDialogAction { save, delete }

class ShelfEditDialogResult {
  final ShelfEditDialogAction action;
  final String? name;
  final String? description;
  final String? icon;
  final String? color;

  const ShelfEditDialogResult({
    required this.action,
    this.name,
    this.description,
    this.icon,
    this.color,
  });
}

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
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    final colors = ShelfColors.shelfColors.keys.toList();
    final icons = ShelfIcons.icons.keys.toList();

    Future<void> confirmDelete() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => M3ESurface(
          child: M3EDialog(
            icon: const Icon(M3EIcons.delete_outline),
            title: 'Delete Shelf?',
            content: Text(
              'Are you sure you want to delete "${shelf!.name}"? Fics on this shelf will not be deleted.',
              style: typeScale.bodyMedium,
            ),
            actions: [
              M3EButton.text(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              M3EButton.text(
                onPressed: () => Navigator.pop(dialogContext, true),
                decoration: M3EButtonDecoration(
                  foregroundColor: WidgetStateProperty.all(scheme.error),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        Navigator.pop(context, const ShelfEditDialogResult(action: .delete));
      }
    }

    return M3ESurface(
      child: M3EDialog(
        icon: Icon(shelf == null ? M3EIcons.add_circle_outline : M3EIcons.edit),
        title: shelf == null ? 'Add Shelf' : 'Edit Shelf',
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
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
              Text('Icon', style: typeScale.titleSmall),
              const SizedBox(height: 8),
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outline.alphaPercent(20)),
                  borderRadius: .circular(M3EShapes.small),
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
                      borderRadius: .circular(M3EShapes.small),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? scheme.primary.alphaPercent(10) : Colors.transparent,
                          borderRadius: .circular(M3EShapes.small),
                          border: isSelected ? Border.all(color: scheme.primary, width: 2) : null,
                        ),
                        child: Icon(
                          iconData,
                          color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              Text('Shelf Color', style: typeScale.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: colors.map((colorName) {
                  final color = ShelfColors.parseColor(colorName);
                  final isSelected = selectedColor.value == colorName;

                  return Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: .circle,
                      border: isSelected ? Border.all(color: scheme.primary, width: 3) : null,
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
                  ).onTap(() => selectedColor.value = colorName);
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          M3EButton.text(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          if (shelf != null)
            M3EButton.text(
              onPressed: confirmDelete,
              decoration: M3EButtonDecoration(
                foregroundColor: WidgetStateProperty.all(scheme.error),
              ),
              child: const Text('Delete'),
            ),
          M3EButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(
                  context,
                  ShelfEditDialogResult(
                    action: .save,
                    name: nameController.text,
                    description: descriptionController.text.isEmpty
                        ? null
                        : descriptionController.text,
                    icon: selectedIcon.value,
                    color: selectedColor.value,
                  ),
                );
              }
            },
            child: Text(shelf == null ? 'Create Shelf' : 'Save Changes'),
          ),
        ],
      ),
    );
  }
}
