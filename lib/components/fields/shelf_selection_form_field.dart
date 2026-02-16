import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:flutter/material.dart';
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
      final result = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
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

    return CustomInputWrapper(
      child: InputDecorator(
        isEmpty: selectedShelves.isEmpty,
        decoration: InputDecoration(
          floatingLabelBehavior: .always,
          labelText: labelText,
          helperText: helperText,
        ),
        child: InkWell(
          onTap: openShelfSelection,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Icon(Icons.shelves, size: 18, color: context.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      selectedShelves.isEmpty
                          ? 'Select shelves...'
                          : '${selectedShelves.length} shelf${selectedShelves.length == 1 ? '' : 'ves'} selected',
                      style: context.bodyMedium?.copyWith(
                        color: selectedShelves.isEmpty ? context.outline : context.onSurface,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_drop_down_rounded, color: context.onSurfaceVariant),
                ],
              ),
              if (selectedShelves.isNotEmpty)
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: selectedShelves.map((s) {
                    final color = ShelfColors.parseColor(s.color);
                    return Container(
                      padding: const .symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color:
                            color?.withAlpha((0.1 * 255).round()) ??
                            context.surfaceContainerHighest,
                        borderRadius: .circular(4),
                        border: Border.all(
                          color:
                              color?.withAlpha((0.3 * 255).round()) ??
                              context.outline.withAlpha((0.3 * 255).round()),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: .min,
                        children: [
                          Icon(ShelfIcons.getIcon(s.icon), size: 12, color: color),
                          const SizedBox(width: 4),
                          Text(s.name, style: const TextStyle(fontSize: 10)),
                        ],
                      ),
                    );
                  }).toList(),
                ).paddingOnly(top: 8),
            ],
          ),
        ),
      ),
    );
  }
}
