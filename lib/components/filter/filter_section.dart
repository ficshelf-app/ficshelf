import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class FilterSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const FilterSection({super.key, required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    final sectionTone = context.semanticColors.metadata;

    return Container(
      padding: const .all(12),
      decoration: BoxDecoration(
        color: context.surfaceContainerLow.alphaPercent(50),
        borderRadius: .circular(20),
        border: Border.all(color: context.outlineVariant.alphaPercent(30)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const .all(6),
                decoration: BoxDecoration(
                  color: sectionTone.container.alphaPercent(50),
                  shape: .circle,
                ),
                child: Icon(icon, size: 16, color: sectionTone.color),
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

class SelectionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;

  const SelectionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: 200.ms,
      padding: const .symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? context.primary : context.surface,
        borderRadius: .circular(12),
        border: Border.all(
          color: isSelected ? context.primary : context.outlineVariant.alphaPercent(50),
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: context.primary.alphaPercent(20),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Text(
            label,
            style: context.labelMedium?.copyWith(
              color: isSelected ? context.onPrimary : context.onSurfaceVariant,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    ).onTap(onTap);
  }
}

class SelectionChipOption<T> {
  final T value;
  final String label;
  final Widget? leading;
  final Widget? trailing;

  const SelectionChipOption({
    required this.value,
    required this.label,
    this.leading,
    this.trailing,
  });
}

class SelectionChipGroup<T> extends StatelessWidget {
  final Iterable<SelectionChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double spacing;
  final double runSpacing;

  const SelectionChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.spacing = 6,
    this.runSpacing = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      children: options.map((option) {
        return SelectionChip(
          label: option.label,
          leading: option.leading,
          trailing: option.trailing,
          isSelected: selected == option.value,
          onTap: () => onChanged(option.value),
        );
      }).toList(),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: FilterSection)
Widget buildFilterSectionUseCase(BuildContext context) {
  return FilterSection(
    title: 'Sort By',
    icon: Icons.sort,
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SelectionChip(label: 'Title', isSelected: true, onTap: () {}),
        SelectionChip(label: 'Date Added', isSelected: false, onTap: () {}),
      ],
    ),
  );
}

@widgetbook.UseCase(name: 'Default', type: SelectionChip)
Widget buildSelectionChipUseCase(BuildContext context) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      SelectionChip(label: 'Selected', isSelected: true, onTap: () {}),
      const SizedBox(width: 16),
      SelectionChip(label: 'Unselected', isSelected: false, onTap: () {}),
    ],
  );
}
