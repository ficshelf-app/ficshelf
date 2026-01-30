import 'package:awesome_extensions/awesome_extensions_flutter.dart';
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

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: .circular(2),
            color: context.colorScheme.outline.withAlpha(128),
          ),
        ).toCenter().paddingSymmetric(vertical: 12),
        Text(
          "Sort By",
          style: context.titleMedium?.copyWith(fontWeight: .bold),
        ).paddingSymmetric(horizontal: 16),
        const SizedBox(height: 12),
        Wrap(
          spacing: 4,
          runSpacing: kIsDesktop ? 4 : -4,
          alignment: .center,
          children: sortOptions.entries.map((e) {
            return ChoiceChip(
              visualDensity: .compact,
              label: Text(e.value),
              selected: localField.value.value == e.key,
              onSelected: (selected) {
                if (selected) localField.value = .fromValue(e.key);
              },
            );
          }).toList(),
        ).paddingSymmetric(horizontal: 16),
        const SizedBox(height: 12),
        Text(
          "Order",
          style: context.titleMedium?.copyWith(fontWeight: .bold),
        ).paddingSymmetric(horizontal: 16),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text("Ascending"), icon: Icon(Icons.arrow_upward)),
            ButtonSegment(
              value: false,
              label: Text("Descending"),
              icon: Icon(Icons.arrow_downward),
            ),
          ],
          selected: {localAscending.value},
          onSelectionChanged: (newSelection) {
            localAscending.value = newSelection.first;
          },
        ).paddingSymmetric(horizontal: 16),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: apply,
          child: const Text("Apply Sort"),
        ).paddingSymmetric(horizontal: 16, vertical: 8),
        const SizedBox(height: 16),
      ],
    );
  }
}
