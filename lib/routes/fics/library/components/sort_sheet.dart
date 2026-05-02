import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/filter/filter_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class SortSheet extends HookWidget {
  final String initialField;
  final bool initialAscending;
  final Map<String, String> sortOptions;

  const SortSheet({
    super.key,
    required this.initialField,
    required this.initialAscending,
    required this.sortOptions,
  });

  @override
  Widget build(BuildContext context) {
    final localField = useState(initialField);
    final localAscending = useState(initialAscending);

    void apply() {
      Navigator.pop(context, {
        'sortField': localField.value,
        'sortAscending': localAscending.value,
      });
    }

    return CustomFilterSheet(
      title: 'Sort',
      horizontalPadding: 12,
      footer: FilterSheetPrimaryAction(label: 'Apply Sort', onPressed: apply),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 12,
          children: [
            FilterSection(
              title: 'Sort By',
              icon: Icons.sort_rounded,
              child: SelectionChipGroup<String>(
                selected: localField.value,
                options: sortOptions.entries.map((e) {
                  return SelectionChipOption(value: e.key, label: e.value);
                }),
                onChanged: (value) => localField.value = value,
              ),
            ),
            FilterSection(
              title: 'Order',
              icon: Icons.unfold_more_rounded,
              child: SelectionChipGroup<bool>(
                selected: localAscending.value,
                options: const [
                  SelectionChipOption(value: true, label: 'Ascending'),
                  SelectionChipOption(value: false, label: 'Descending'),
                ],
                onChanged: (value) => localAscending.value = value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: SortSheet)
Widget buildSortSheetUseCase(BuildContext context) {
  return const SortSheet(
    initialField: 'addedAt',
    initialAscending: false,
    sortOptions: {
      'addedAt': 'Date Added',
      'title': 'Title',
      'author': 'Author',
      'words': 'Word Count',
    },
  );
}
