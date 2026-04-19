import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/components/filter/filter_section.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class FilterSheet extends HookWidget {
  final FilterState initialState;

  const FilterSheet({super.key, required this.initialState});

  @override
  Widget build(BuildContext context) {
    final state = useState<FilterState>(initialState);
    final dateRangeController = useTextEditingController();

    useEffect(() {
      if (state.value.startDate != null && state.value.endDate != null) {
        dateRangeController.text =
            '${DateFormat("MM/dd/yy").format(state.value.startDate!)} - ${DateFormat("MM/dd/yy").format(state.value.endDate!)}';
      } else {
        dateRangeController.text = '';
      }
      return null;
    }, [state.value.startDate, state.value.endDate]);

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
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Flexible(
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
                      onChanged: (ficStatus) =>
                          state.value = state.value.copyWith(ficStatus: ficStatus),
                    ),
                  ),
                  FilterSection(
                    title: 'Rating',
                    icon: Icons.star_rounded,
                    child: StarRatingFormField(
                      value: state.value.ratingMin ?? 0,
                      size: 36,
                      onChanged: (v) =>
                          state.value = state.value.copyWith(ratingMin: v == 0 ? null : v),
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
                    child: _DatePresetList(
                      selectedPreset: state.value.datePreset ?? 'all',
                      onChanged: (preset, start, end) {
                        state.value = state.value.copyWith(
                          datePreset: preset,
                          startDate: start,
                          endDate: end,
                        );
                      },
                      dateRangeController: dateRangeController,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
              onPressed: () => Navigator.pop(context, state.value),
              style: FilledButton.styleFrom(
                padding: const .symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                textStyle: context.titleMedium?.copyWith(fontWeight: .bold),
              ),
              child: const Text('Apply Filters'),
            ),
          ),
        ],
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

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: statuses.map((status) {
        final isSelected = (selectedStatus == null && status == .all) || selectedStatus == status;
        return SelectionChip(
          label: status.label,
          isSelected: isSelected,
          onTap: () => onChanged(status == .all ? null : status),
        );
      }).toList(),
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

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: ranges.map((range) {
        final isSelected = wordsMin == range.$1 && wordsMax == range.$2;
        return SelectionChip(
          label: range.$3,
          isSelected: isSelected,
          onTap: () => onChanged(range.$1, range.$2),
        );
      }).toList(),
    );
  }
}

class _DatePresetList extends HookWidget {
  final String selectedPreset;
  final void Function(String preset, DateTime? start, DateTime? end) onChanged;
  final TextEditingController dateRangeController;

  const _DatePresetList({
    required this.selectedPreset,
    required this.onChanged,
    required this.dateRangeController,
  });

  @override
  Widget build(BuildContext context) {
    final presets = ['all', 'month', 'year', 'last_month', 'last_year', 'custom'];
    final selectedRange = useState<DateTimeRange?>(null);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        ...presets.map((p) {
          final isSelected = selectedPreset == p;
          return SelectionChip(
            label: labelForPreset(p),
            isSelected: isSelected,
            onTap: () async {
              if (p == 'custom') {
                final pickedRange = await showRangePickerDialog(
                  context: context,
                  minDate: DateTime(2000),
                  maxDate: DateTime.now().add(const Duration(days: 365)),
                  selectedRange: selectedRange.value,
                  width: .infinity,
                  padding: const .symmetric(horizontal: 16),
                );
                if (pickedRange != null) {
                  selectedRange.value = pickedRange;
                  onChanged('custom', pickedRange.start, pickedRange.end);
                }
              } else {
                onChanged(p, null, null);
              }
            },
          );
        }),
        if (selectedPreset == 'custom')
          ClearableTextFormField(
            controller: dateRangeController,
            labelText: 'Date Range',
            readOnly: true,
            onTap: () async {
              final pickedRange = await showRangePickerDialog(
                context: context,
                minDate: DateTime(2000),
                maxDate: DateTime.now().add(const Duration(days: 365)),
                selectedRange: selectedRange.value,
                width: .infinity,
                padding: const .symmetric(horizontal: 16),
              );
              if (pickedRange != null) {
                selectedRange.value = pickedRange;
                onChanged('custom', pickedRange.start, pickedRange.end);
              }
            },
          ).paddingOnly(top: 8).animate().fadeIn().slideY(begin: -0.2),
      ],
    );
  }
}

class _FicStatusGrid extends StatelessWidget {
  final FicStatus? selectedStatus;
  final ValueChanged<FicStatus?> onChanged;

  const _FicStatusGrid({required this.selectedStatus, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final statuses = [null, FicStatus.ongoing, FicStatus.complete];
    final labels = ['Any', FicStatus.ongoing.label, FicStatus.complete.label];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: .generate(statuses.length, (i) {
        final isSelected = selectedStatus == statuses[i];
        return SelectionChip(
          label: labels[i],
          isSelected: isSelected,
          onTap: () => onChanged(statuses[i]),
        );
      }),
    );
  }
}
