import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_filter_sheet.dart';
import 'package:ficshelf/core/widgets/domain/date_preset_selector.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/filter_section.dart';
import 'package:ficshelf/features/fics/library/data/filter_state.dart';
import 'package:ficshelf/features/fics/library/widgets/filter_chip_grids.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FilterSheet extends HookWidget {
  final FilterState initialState;

  const FilterSheet({super.key, required this.initialState});

  @override
  Widget build(BuildContext context) {
    final state = useState<FilterState>(initialState);

    return CustomFilterSheet(
      title: 'Filters',
      horizontalPadding: 12,
      actions: [
        TextButton(
          onPressed: () => state.value = const FilterState(),
          style: TextButton.styleFrom(foregroundColor: context.onSurfaceVariant),
          child: const Text('Clear All'),
        ),
      ],
      footer: FilterSheetPrimaryAction(
        label: 'Apply Filters',
        onPressed: () => Navigator.pop(context, state.value),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            FilterSection(
              title: 'Read Status',
              icon: Icons.auto_stories_rounded,
              child: FilterStatusGrid(
                selectedStatus: state.value.readStatus,
                onChanged: (status) => state.value = state.value.copyWith(readStatus: status),
              ),
            ),
            FilterSection(
              title: 'Fic Status',
              icon: Icons.pending_actions_rounded,
              child: FilterFicStatusGrid(
                selectedStatus: state.value.ficStatus,
                onChanged: (ficStatus) => state.value = state.value.copyWith(ficStatus: ficStatus),
              ),
            ),
            FilterSection(
              title: 'Rating',
              icon: Icons.star_rounded,
              child: StarRatingFormField(
                value: state.value.ratingMin ?? 0,
                size: 36,
                onChanged: (v) => state.value = state.value.copyWith(ratingMin: v == 0 ? null : v),
              ).toCenter(),
            ),
            FilterSection(
              title: 'Word Count',
              icon: Icons.reorder_rounded,
              child: FilterWordCountGrid(
                wordsMin: state.value.wordsMin,
                wordsMax: state.value.wordsMax,
                onChanged: (min, max) =>
                    state.value = state.value.copyWith(wordsMin: min, wordsMax: max),
              ),
            ),
            FilterSection(
              title: 'Date Added',
              icon: Icons.calendar_today_rounded,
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
    );
  }
}
