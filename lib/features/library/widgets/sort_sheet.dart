import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';

import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final localField = useState(initialField);
    final localAscending = useState(initialAscending);

    void apply() {
      Navigator.pop(context, {
        'sortField': localField.value,
        'sortAscending': localAscending.value,
      });
    }

    return M3ESurface(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 4, 12),
            child: Text(
              'Sort',
              style: theme.typeScale.headlineSmall.copyWith(
                fontWeight: .bold,
                color: scheme.onSurface,
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.sm,
                children: [
                  FilterSection(
                    title: 'Sort By',
                    icon: M3EIcons.sort_rounded,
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
                    icon: M3EIcons.unfold_more_rounded,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: M3EButton(
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
              onPressed: apply,
              child: const Text('Apply Sort'),
            ),
          ),
        ],
      ),
    );
  }
}
