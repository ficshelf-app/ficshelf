import 'package:awesome_extensions/awesome_extensions_flutter.dart';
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
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: [
                  FilterSection(
                    title: 'Sort By',
                    icon: Icons.sort_rounded,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: sortOptions.entries.map((e) {
                        final isSelected = localField.value == e.key;
                        return SelectionChip(
                          label: e.value,
                          isSelected: isSelected,
                          onTap: () => localField.value = e.key,
                        );
                      }).toList(),
                    ),
                  ),
                  FilterSection(
                    title: 'Order',
                    icon: Icons.unfold_more_rounded,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        SelectionChip(
                          label: 'Ascending',
                          isSelected: localAscending.value,
                          onTap: () => localAscending.value = true,
                        ),
                        SelectionChip(
                          label: 'Descending',
                          isSelected: !localAscending.value,
                          onTap: () => localAscending.value = false,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              borderRadius: .circular(16),
              boxShadow: [
                BoxShadow(
                  color: context.primary.alphaPercent(30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: apply,
              style: FilledButton.styleFrom(
                padding: const .symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                textStyle: context.titleMedium?.copyWith(fontWeight: .bold),
              ),
              child: const Text('Apply Sort'),
            ),
          ),
        ],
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

