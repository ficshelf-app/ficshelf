import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfMetaStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const ShelfMetaStat({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Text(
          '$label $value',
          style: typeScale.bodySmall.copyWith(color: scheme.onSurface, fontWeight: .w700),
        ),
      ],
    );
  }
}
