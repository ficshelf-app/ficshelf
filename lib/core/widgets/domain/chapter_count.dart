import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ChapterCount extends StatelessWidget {
  const new({
    required this.current,
    required this.color,
    super.key,
    this.total,
    this.compact = false,
  });
  final int current;
  final int? total;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final typeScale = M3ETheme.of(context).typeScale;
    final number = compact ? typeScale.headlineSmall : typeScale.displayMedium;
    final body = compact ? typeScale.bodyMedium : typeScale.bodyLarge;
    final total = this.total;

    return Row(
      crossAxisAlignment: .baseline,
      textBaseline: .alphabetic,
      spacing: compact ? AppSpacing.xs : AppSpacing.sm,
      children: [
        Text(
          '$current',
          style: number.copyWith(fontWeight: AppWeight.display, height: 1, color: color),
        ),
        if (total != null) ...[
          Text(
            compact ? 'of $total' : 'of $total chapters',
            style: body.copyWith(color: color.alphaPercent(75)),
          ),
          const Spacer(),
          Text('${(current / total * 100).round()}%', style: body.copyWith(color: color)),
        ],
      ],
    );
  }
}
