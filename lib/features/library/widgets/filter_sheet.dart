import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/model/search_criteria.dart';
import 'package:ficshelf/core/utils/date_preset.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/selection_chip_group.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/features/library/widgets/filter_chip_grids.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FilterSheet extends HookWidget {
  const new({required this.initialCriteria, super.key});
  final SearchCriteria initialCriteria;

  @override
  Widget build(BuildContext context) {
    final state = useState<SearchCriteria>(initialCriteria);

    return SheetScaffold(
      title: 'Filters',
      titleTrailing: M3EButton(
        style: .text,
        size: .xs,
        onPressed: () => state.value = state.value.clearFilters(),
        child: const Text('Clear all'),
      ),
      primary: M3EButton(
        size: .md,
        onPressed: () => Navigator.pop(context, state.value),
        child: const Text('Apply filters'),
      ),
      children: [
        AppSection.titled(
          title: 'Read status',
          child: FilterStatusGrid(
            selectedStatus: state.value.readStatus,
            onChanged: (status) => state.value = state.value.copyWith(readStatus: status),
          ),
        ),
        AppSection.titled(
          title: 'Fic status',
          child: FilterFicStatusGrid(
            selectedStatus: state.value.ficStatus,
            onChanged: (ficStatus) => state.value = state.value.copyWith(ficStatus: ficStatus),
          ),
        ),
        AppSection.titled(
          title: 'Rating',
          child: StarRatingFormField(
            value: state.value.ratingMin ?? 0,
            size: AppIconSize.xl,
            onChanged: (v) => state.value = state.value.copyWith(ratingMin: v == 0 ? null : v),
          ).toCenter(),
        ),
        AppSection.titled(
          title: 'Word count',
          child: FilterWordCountGrid(
            wordsMin: state.value.wordsMin,
            wordsMax: state.value.wordsMax,
            onChanged: (min, max) =>
                state.value = state.value.copyWith(wordsMin: min, wordsMax: max),
          ),
        ),
        AppSection.titled(
          title: 'Date added',
          child: SelectionChipGroup<String>(
            selected: state.value.datePreset ?? 'all',
            options: const [
              'all',
              'month',
              'year',
              'last_month',
              'last_year',
            ].map((preset) => SelectionChipOption(value: preset, label: labelForPreset(preset))),
            onChanged: (preset) => state.value = state.value.copyWith(datePreset: preset),
          ),
        ),
      ],
    );
  }
}
