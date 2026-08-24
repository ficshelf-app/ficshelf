import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class ShelfMetaStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const ShelfMetaStat({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, size: 16, color: context.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Text(
          '$label $value',
          style: context.bodySmall?.copyWith(color: context.onSurface, fontWeight: .w700),
        ),
      ],
    );
  }
}
