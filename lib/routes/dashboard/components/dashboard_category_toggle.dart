import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';

class DashboardCategoryToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const DashboardCategoryToggle({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: .circular(AppRadius.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: selected ? context.secondaryContainer : Colors.transparent,
          borderRadius: .circular(AppRadius.sm),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: context.primary.alphaPercent(20),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: context.bodySmall?.copyWith(
            color: selected ? context.onSecondaryContainer : context.primary,
            fontWeight: selected ? .bold : .normal,
            fontSize: AppTypeScale.label,
          ),
        ),
      ),
    );
  }
}
