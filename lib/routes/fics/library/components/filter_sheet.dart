import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/date_preset_selector.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/components/filter/filter_section.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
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
              child: _StatusGrid(
                selectedStatus: state.value.readStatus,
                onChanged: (status) => state.value = state.value.copyWith(readStatus: status),
              ),
            ),
            FilterSection(
              title: 'Fic Status',
              icon: Icons.pending_actions_rounded,
              child: _FicStatusGrid(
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
              child: _WordCountGrid(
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

class _StatusGrid extends StatelessWidget {
  final ReadStatus? selectedStatus;
  final ValueChanged<ReadStatus?> onChanged;

  const _StatusGrid({required this.selectedStatus, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final statuses = [
      ReadStatus.all,
      ReadStatus.unread,
      ReadStatus.reading,
      ReadStatus.finished,
      ReadStatus.abandoned,
    ];

    return SelectionChipGroup<ReadStatus>(
      selected: selectedStatus ?? ReadStatus.all,
      options: statuses.map((status) => SelectionChipOption(value: status, label: status.label)),
      onChanged: (status) => onChanged(status == .all ? null : status),
    );
  }
}

class _WordCountGrid extends StatelessWidget {
  final int? wordsMin;
  final int? wordsMax;
  final void Function(int? min, int? max) onChanged;

  const _WordCountGrid({required this.wordsMin, required this.wordsMax, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final ranges = [
      (null, null, 'Any'),
      (null, 1000, '< 1k'),
      (1000, 10000, '1k - 10k'),
      (10000, 50000, '10k - 50k'),
      (50000, null, '50k+'),
    ];

    return SelectionChipGroup<(int?, int?, String)>(
      selected: ranges.firstWhere((range) => wordsMin == range.$1 && wordsMax == range.$2),
      options: ranges.map((range) => SelectionChipOption(value: range, label: range.$3)),
      onChanged: (range) => onChanged(range.$1, range.$2),
    );
  }
}

class _FicStatusGrid extends StatelessWidget {
  final FicStatus? selectedStatus;
  final ValueChanged<FicStatus?> onChanged;

  const _FicStatusGrid({required this.selectedStatus, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SelectionChipGroup<FicStatus?>(
      selected: selectedStatus,
      options: [
        const SelectionChipOption(value: null, label: 'Any'),
        SelectionChipOption(value: FicStatus.ongoing, label: FicStatus.ongoing.label),
        SelectionChipOption(value: FicStatus.complete, label: FicStatus.complete.label),
      ],
      onChanged: onChanged,
    );
  }
}
