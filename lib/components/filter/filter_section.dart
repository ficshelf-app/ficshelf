import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// A reusable section widget for filter/sort/shelf selection sheets.
/// Provides a consistent layout with a title, icon, and child content.
class FilterSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const FilterSection({super.key, required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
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
                  color: context.primaryContainer.alphaPercent(40),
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

/// A reusable selection chip widget for filter/sort/shelf selection.
/// Provides consistent styling for selectable options.
class SelectionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;
  final Color? selectedColor;

  const SelectionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.leading,
    this.trailing,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveSelectedColor = selectedColor ?? context.primary;

    return AnimatedContainer(
      duration: 200.ms,
      padding: const .symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? effectiveSelectedColor : context.surface,
        borderRadius: .circular(12),
        border: Border.all(
          color: isSelected ? effectiveSelectedColor : context.outlineVariant.alphaPercent(50),
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: effectiveSelectedColor.alphaPercent(20),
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
              color: isSelected ? Colors.white : context.onSurfaceVariant,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    ).onTap(onTap);
  }
}
