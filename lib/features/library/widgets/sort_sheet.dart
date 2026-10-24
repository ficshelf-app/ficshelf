import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef SortResult = ({String sortField, bool sortAscending});

class SortSheet extends HookWidget {
  const new({
    required this.initialField,
    required this.initialAscending,
    required this.sortOptions,
    super.key,
  });
  final String initialField;
  final bool initialAscending;
  final Map<String, String> sortOptions;

  @override
  Widget build(BuildContext context) {
    final localField = useState(initialField);
    final localAscending = useState(initialAscending);

    void apply() {
      Navigator.pop<SortResult>(context, (
        sortField: localField.value,
        sortAscending: localAscending.value,
      ));
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        const SheetTitle('Sort'),
        Flexible(
          child: SingleChildScrollView(
            padding: const .only(bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: AppSpacing.lg,
              children: [
                FilterSection(
                  title: 'Sort By',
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
        ),
        SheetActionBar(
          primary: M3EButton(size: .md, onPressed: apply, child: const Text('Apply Sort')),
        ),
      ],
    );
  }
}
