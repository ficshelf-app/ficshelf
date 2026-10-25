import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfMetaStat extends StatelessWidget {
  const new({required this.label, required this.value, required this.icon, super.key, this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final effectiveColor = color ?? scheme.onSurfaceVariant;

    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        Icon(icon, size: AppIconSize.sm, color: effectiveColor),
        Text(
          '$value $label',
          style: typeScale.labelSmall.copyWith(color: scheme.onSurface, fontWeight: .w700),
        ),
      ],
    );
  }
}
