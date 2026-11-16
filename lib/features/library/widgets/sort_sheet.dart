import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef SortResult = ({String sortField, bool sortAscending});

typedef _SortOption = ({
  String field,
  String label,
  bool startsAscending,
  String ascendingLabel,
  String descendingLabel,
});

const _sortOptions = <_SortOption>[
  (
    field: 'added_at',
    label: 'Date added',
    startsAscending: false,
    ascendingLabel: 'Oldest first',
    descendingLabel: 'Newest first',
  ),
  (
    field: 'finished_at',
    label: 'Date finished',
    startsAscending: false,
    ascendingLabel: 'Oldest first',
    descendingLabel: 'Newest first',
  ),
  (
    field: 'updated_at',
    label: 'Last updated',
    startsAscending: false,
    ascendingLabel: 'Oldest first',
    descendingLabel: 'Newest first',
  ),
  (
    field: 'title',
    label: 'Title',
    startsAscending: true,
    ascendingLabel: 'A → Z',
    descendingLabel: 'Z → A',
  ),
  (
    field: 'author',
    label: 'Author',
    startsAscending: true,
    ascendingLabel: 'A → Z',
    descendingLabel: 'Z → A',
  ),
  (
    field: 'words',
    label: 'Word count',
    startsAscending: false,
    ascendingLabel: 'Shortest first',
    descendingLabel: 'Longest first',
  ),
  (
    field: 'rating',
    label: 'Rating',
    startsAscending: false,
    ascendingLabel: 'Lowest first',
    descendingLabel: 'Highest first',
  ),
];

/// Tapping a row applies it and closes the sheet. Tapping the active row flips
/// its direction.
class SortSheet extends StatelessWidget {
  const new({required this.currentField, required this.currentAscending, super.key});
  final String currentField;
  final bool currentAscending;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    void choose(_SortOption option) {
      final isActive = option.field == currentField;
      Navigator.pop<SortResult>(context, (
        sortField: option.field,
        sortAscending: isActive ? !currentAscending : option.startsAscending,
      ));
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        const SheetTitle('Sort by'),
        Flexible(
          child: M3EList.scrollable(
            controller: PrimaryScrollController.of(context),
            shrinkWrap: true,
            itemCount: _sortOptions.length,
            color: scheme.surfaceContainerHigh,
            innerRadius: AppRadius.cornerJoin,
            margin: const .fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.lg),
            padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
            semanticLabelBuilder: (index) => _sortOptions[index].label,
            onTap: (index) => choose(_sortOptions[index]),
            itemBuilder: (context, index) {
              final option = _sortOptions[index];
              final isActive = option.field == currentField;
              return M3EListItem(
                headline: option.label,
                selected: isActive,
                trailing: isActive
                    ? Row(
                        mainAxisSize: .min,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(
                            currentAscending ? option.ascendingLabel : option.descendingLabel,
                            style: theme.typeScale.labelLarge.copyWith(color: scheme.primary),
                          ),
                          Icon(
                            currentAscending
                                ? M3EIcons.arrow_upward_rounded
                                : M3EIcons.arrow_downward,
                            size: AppIconSize.md,
                            color: scheme.primary,
                          ),
                        ],
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}
