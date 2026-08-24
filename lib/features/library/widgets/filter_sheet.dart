import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/domain/date_preset_selector.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/features/library/data/filter_state.dart';
import 'package:ficshelf/features/library/widgets/filter_chip_grids.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FilterSheet extends HookWidget {
  final FilterState initialState;

  const FilterSheet({super.key, required this.initialState});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final state = useState<FilterState>(initialState);

    return M3ESurface(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filters',
                    style: theme.typeScale.headlineSmall.copyWith(
                      fontWeight: .bold,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                M3EButton(
                  style: M3EButtonStyle.text,
                  size: M3EButtonSize.xs,
                  onPressed: () => state.value = const FilterState(),
                  child: const Text('Clear All'),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 8,
                children: [
                  FilterSection(
                    title: 'Read Status',
                    icon: M3EIcons.auto_stories_rounded,
                    child: FilterStatusGrid(
                      selectedStatus: state.value.readStatus,
                      onChanged: (status) => state.value = state.value.copyWith(readStatus: status),
                    ),
                  ),
                  FilterSection(
                    title: 'Fic Status',
                    icon: M3EIcons.pending_actions_rounded,
                    child: FilterFicStatusGrid(
                      selectedStatus: state.value.ficStatus,
                      onChanged: (ficStatus) =>
                          state.value = state.value.copyWith(ficStatus: ficStatus),
                    ),
                  ),
                  FilterSection(
                    title: 'Rating',
                    icon: M3EIcons.star_rounded,
                    child: StarRatingFormField(
                      value: state.value.ratingMin ?? 0,
                      size: 36,
                      onChanged: (v) =>
                          state.value = state.value.copyWith(ratingMin: v == 0 ? null : v),
                    ).toCenter(),
                  ),
                  FilterSection(
                    title: 'Word Count',
                    icon: M3EIcons.reorder_rounded,
                    child: FilterWordCountGrid(
                      wordsMin: state.value.wordsMin,
                      wordsMax: state.value.wordsMax,
                      onChanged: (min, max) =>
                          state.value = state.value.copyWith(wordsMin: min, wordsMax: max),
                    ),
                  ),
                  FilterSection(
                    title: 'Date Added',
                    icon: M3EIcons.calendar_today_rounded,
                    child: DatePresetSelector(
                      selectedPreset: state.value.datePreset ?? 'all',
                      startDate: state.value.startDate,
                      endDate: state.value.endDate,
                      style: .chips,
                      openRangeOnCustomSelect: true,
                      dateFormatPattern: 'MM/dd/yy',
                      onChanged: (selection) {
                        state.value = state.value.copyWith(
                          datePreset: selection.preset,
                          startDate: selection.startDate,
                          endDate: selection.endDate,
                        );
                      },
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
              onPressed: () => Navigator.pop(context, state.value),
              child: const Text('Apply Filters'),
            ),
          ),
        ],
      ),
    );
  }
}
