import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ShelfSelectionFormField extends HookWidget {
  final List<String> initialSelectedShelfIds;
  final ValueChanged<List<String>> onChanged;
  final String? labelText;
  final String? helperText;
  final bool allowMultiple;

  const ShelfSelectionFormField({
    required this.initialSelectedShelfIds,
    required this.onChanged,
    this.labelText = 'Shelves',
    this.helperText,
    this.allowMultiple = true,
    super.key,
  });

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
      final result = await M3EBottomSheet.show<List<String>>(
        context,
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

    return M3ETextFormField(
      label: labelText ?? 'Shelves',
      supportingText: helperText,
      readOnly: true,
      alwaysFloating: true,
      onTap: openShelfSelection,
      // Sized to the field's own line height: an M3EIconButton enforces a
      // >=32px target that would inflate the field past its 56px minHeight.
      trailing: const Icon(M3EIcons.arrow_drop_down_rounded),
      content: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (selectedShelves.isEmpty)
            Text('Select shelves...', style: context.bodyMedium?.copyWith(color: context.outline))
          else
            for (final shelf in selectedShelves)
              Builder(
                builder: (context) {
                  final color = ShelfColors.parseColor(shelf.color);
                  return Container(
                    padding: const .symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color?.alphaPercent(10) ?? context.surfaceContainerHighest,
                      borderRadius: .circular(AppRadius.xs),
                      border: Border.all(
                        color: color?.alphaPercent(30) ?? context.outline.alphaPercent(30),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Icon(ShelfIcons.getIcon(shelf.icon), size: 12, color: color),
                        const SizedBox(width: AppSpacing.xs),
                        Text(shelf.name, style: const TextStyle(fontSize: AppTypeScale.caption)),
                      ],
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}
