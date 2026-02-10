import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class UnifiedFilterSheet extends HookWidget {
  final FilterState initialState;

  const UnifiedFilterSheet({super.key, required this.initialState});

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
                  _FilterSection(
                    title: 'Read Status',
                    icon: Icons.auto_stories_rounded,
                    child: _StatusGrid(
                      selectedStatus: state.value.readStatus,
                      onChanged: (status) => state.value = state.value.copyWith(readStatus: status),
                    ),
                  ),
                  _FilterSection(
                    title: 'Rating',
                    icon: Icons.star_rounded,
                    child: Center(
                      child: StarRatingFormField(
                        value: state.value.ratingMin ?? 0,
                        size: 36,
                        onChanged: (v) =>
                            state.value = state.value.copyWith(ratingMin: v == 0 ? null : v),
                      ),
                    ),
                  ),
                  _FilterSection(
                    title: 'Word Count',
                    icon: Icons.reorder_rounded,
                    child: _WordCountGrid(
                      wordsMin: state.value.wordsMin,
                      wordsMax: state.value.wordsMax,
                      onChanged: (min, max) =>
                          state.value = state.value.copyWith(wordsMin: min, wordsMax: max),
                    ),
                  ),
                  _FilterSection(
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
                  color: context.primary.withValues(alpha: 0.3),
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

class _FilterSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _FilterSection({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .all(12),
      decoration: BoxDecoration(
        color: context.surfaceContainerLow.withValues(alpha: 0.5),
        borderRadius: .circular(20),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const .all(6),
                decoration: BoxDecoration(
                  color: context.primaryContainer.withValues(alpha: 0.4),
                  shape: .circle,
                ),
                child: Icon(icon, size: 16, color: context.primary),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: context.titleSmall?.copyWith(fontWeight: .bold, color: context.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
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
        return _SelectionChip(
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
        return _SelectionChip(
          label: range.$3,
          isSelected: isSelected,
          onTap: () => onChanged(range.$1, range.$2),
        );
      }).toList(),
    );
  }
}

class _SelectionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const .symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.primary : context.surface,
          borderRadius: .circular(12),
          border: Border.all(
            color: isSelected ? context.primary : context.outlineVariant.withValues(alpha: 0.5),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: context.primary.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: context.labelMedium?.copyWith(
            color: isSelected ? context.onPrimary : context.onSurfaceVariant,
            fontWeight: isSelected ? .bold : .w500,
          ),
        ),
      ),
    );
  }
}

class _DatePresetList extends StatelessWidget {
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

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        ...presets.map((p) {
          final isSelected = selectedPreset == p;
          return _SelectionChip(
            label: labelForPreset(p),
            isSelected: isSelected,
            onTap: () async {
              if (p == 'custom') {
                final pickedRange = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(colorScheme: context.colorScheme),
                      child: child!,
                    );
                  },
                );
                if (pickedRange != null) {
                  onChanged('custom', pickedRange.start, pickedRange.end);
                }
              } else {
                onChanged(p, null, null);
              }
            },
          );
        }),
        if (selectedPreset == 'custom')
          Padding(
            padding: const .only(top: 8),
            child: ClearableTextFormField(
              controller: dateRangeController,
              labelText: 'Date Range',
              readOnly: true,
              onTap: () async {
                final pickedRange = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (pickedRange != null) {
                  onChanged('custom', pickedRange.start, pickedRange.end);
                }
              },
            ),
          ).animate().fadeIn().slideY(begin: -0.2),
      ],
    );
  }
}
