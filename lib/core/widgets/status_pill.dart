import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class StatusPill extends StatelessWidget {
  const new({required this.label, required this.color, this.background, super.key});

  final String label;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        color: background ?? color.alphaPercent(15),
        borderRadius: .circular(AppRadius.xs),
      ),
      child: Text(
        label.toUpperCase(),
        style: M3ETheme.of(context).typeScale.bodySmall
            .copyWith(fontSize: AppTypeScale.micro, fontWeight: AppWeight.medium, color: color),
      ),
    );
  }
}
