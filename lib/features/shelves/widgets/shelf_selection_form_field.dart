import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/shelves/widgets/shelf_selection_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfSelectionFormField extends HookWidget {
  const new({required this.selection, this.labelText = 'Shelves', super.key});
  final ValueNotifier<List<String>> selection;
  final String labelText;

  @override
  Widget build(BuildContext context) {
    final shelvesSnapshot = useStream(
      useMemoized(() => getIt<ShelvesDao>().getAllShelves().watch()),
    );
    final selectedIds = useValueListenable(selection);

    final selectedShelves = useMemoized(
      () => (shelvesSnapshot.data ?? []).where((s) => selectedIds.contains(s.id)).toList(),
      [shelvesSnapshot.data, selectedIds],
    );

    Future<void> openShelfSelection() async {
      final result = await showM3EModalBottomSheet<List<String>>(
        context: context,
        builder: (context) => ShelfSelectionSheet(initialSelectedShelfIds: selection.value),
      );
      if (result != null) selection.value = result;
    }

    final hasShelves = selectedShelves.isNotEmpty;

    return M3ETextFormField(
      label: labelText,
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
                      M3EChip(
                        type: .input,
                        leading: ShelfIcon(icon: shelf.icon, color: shelf.color),
                        label: shelf.name,
                        onPressed: openShelfSelection,
                        onDeleted: () => selection.value = [
                          for (final id in selection.value)
                            if (id != shelf.id) id,
                        ],
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
