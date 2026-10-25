import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfSelectionFormField extends HookWidget {
  const new({
    required this.initialSelectedShelfIds,
    required this.onChanged,
    this.labelText = 'Shelves',
    this.helperText,
    this.allowMultiple = true,
    super.key,
  });
  final List<String> initialSelectedShelfIds;
  final ValueChanged<List<String>> onChanged;
  final String? labelText;
  final String? helperText;
  final bool allowMultiple;

  @override
  Widget build(BuildContext context) {
    final shelvesDao = getIt<ShelvesDao>();
    final shelvesSnapshot = useStream(shelvesDao.getAllShelves().watch());
    final selectedIds = useState<List<String>>(initialSelectedShelfIds);

    final selectedShelves = useMemoized(
      () => (shelvesSnapshot.data ?? []).where((s) => selectedIds.value.contains(s.id)).toList(),
      [shelvesSnapshot.data, selectedIds.value],
    );

    useEffect(() {
      selectedIds.value = initialSelectedShelfIds;
      return null;
    }, [initialSelectedShelfIds]);

    Future<void> openShelfSelection() async {
      final result = await showM3EModalBottomSheet<List<String>>(
        context: context,
        builder: (context) => ShelfSelectionSheet(
          initialSelectedShelfIds: selectedIds.value,
          allowMultiple: allowMultiple,
        ),
      );
      if (result != null) {
        selectedIds.value = result;
        onChanged(result);
      }
    }

    void removeShelf(String id) {
      final updated = selectedIds.value.where((s) => s != id).toList();
      selectedIds.value = updated;
      onChanged(updated);
    }

    final hasShelves = selectedShelves.isNotEmpty;

    return M3ETextFormField(
      label: labelText ?? 'Shelves',
      supportingText: helperText,
      readOnly: true,
      alwaysFloating: hasShelves,
      onTap: openShelfSelection,
      // Sized to the field's own line height: an M3EIconButton enforces a
      // >=32px target that would inflate the field past its 56px minHeight.
      trailing: const Icon(M3EIcons.arrow_drop_down_rounded),
      content: hasShelves
          ? Padding(
              padding: const .symmetric(vertical: AppSpacing.xxs),
              child: M3EChipGroup(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final shelf in selectedShelves)
                      Builder(
                        builder: (context) {
                          final color =
                              ShelfColors.parseColor(shelf.color) ??
                              M3ETheme.of(context).colorScheme.primary;
                          return M3EChip(
                            type: .input,
                            leading: Icon(
                              ShelfIcons.getIcon(shelf.icon),
                              size: AppIconSize.md,
                              color: color,
                            ),
                            label: shelf.name,
                            onPressed: openShelfSelection,
                            onDeleted: () => removeShelf(shelf.id),
                          );
                        },
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
