import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class SortFilterSheet extends HookWidget {
  final String initialField;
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

    return CustomFilterSheet(
      title: 'Sort',
      horizontalPadding: 12,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: [
                  _SortSection(
                    title: 'Sort By',
                    icon: Icons.sort_rounded,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: sortOptions.entries.map((e) {
                        final isSelected = localField.value == e.key;
                        return _SelectionChip(
                          label: e.value,
                          isSelected: isSelected,
                          onTap: () => localField.value = e.key,
                        );
                      }).toList(),
                    ),
                  ),
                  _SortSection(
                    title: 'Order',
                    icon: Icons.unfold_more_rounded,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _SelectionChip(
                          label: 'Ascending',
                          isSelected: localAscending.value,
                          onTap: () => localAscending.value = true,
                        ),
                        _SelectionChip(
                          label: 'Descending',
                          isSelected: !localAscending.value,
                          onTap: () => localAscending.value = false,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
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
              onPressed: apply,
              style: FilledButton.styleFrom(
                padding: const .symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                textStyle: context.titleMedium?.copyWith(fontWeight: .bold),
              ),
              child: const Text('Apply Sort'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SortSection({required this.title, required this.icon, required this.child});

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
