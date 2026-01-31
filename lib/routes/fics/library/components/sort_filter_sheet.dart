import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/modern_filter_sheet.dart';
import 'package:ficshelf/models/sort_field.dart';
import 'package:ficshelf/utils/is_desktop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class SortFilterSheet extends HookWidget {
  final SortField initialField;
  final bool initialAscending;
  final Map<String, String> sortOptions;

  const SortFilterSheet({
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

    return ModernFilterSheet(
      title: 'Sort By',
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: kIsDesktop ? 8 : 0,
            children: sortOptions.entries.map((e) {
              final isSelected = localField.value.value == e.key;
              return ChoiceChip(
                label: Text(e.value),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) localField.value = .fromValue(e.key);
                },
                showCheckmark: false,
                padding: const .symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Order', style: context.titleMedium?.copyWith(fontWeight: .bold)),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Ascending'),
                icon: Icon(Icons.arrow_upward_rounded),
              ),
              ButtonSegment(
                value: false,
                label: Text('Descending'),
                icon: Icon(Icons.arrow_downward_rounded),
              ),
            ],
            selected: {localAscending.value},
            onSelectionChanged: (newSelection) {
              localAscending.value = newSelection.first;
            },
            style: SegmentedButton.styleFrom(
              padding: const .symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: .circular(12)),
            ),
          ),
          const SizedBox(height: 32),
          Container(
            decoration: BoxDecoration(
              borderRadius: .circular(12),
              boxShadow: [
                BoxShadow(
                  color: context.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: apply,
              style: FilledButton.styleFrom(
                padding: const .symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              ),
              child: const Text('Apply Sort'),
            ),
          ),
        ],
      ),
    );
  }
}
