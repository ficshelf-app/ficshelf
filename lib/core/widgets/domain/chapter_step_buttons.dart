import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ChapterStepButtons extends StatelessWidget {
  final int current;
  final int max;
  final ValueChanged<int> onChanged;

  const ChapterStepButtons({
    super.key,
    required this.current,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        M3EIconButton(
          icon: const Icon(M3EIcons.remove_rounded),
          tooltip: 'Previous chapter',
          variant: .tonal,
          onPressed: current > 1 ? () => onChanged(current - 1) : null,
        ),
        M3EIconButton(
          icon: const Icon(M3EIcons.add_rounded),
          tooltip: 'Next chapter',
          variant: .tonal,
          onPressed: current < max ? () => onChanged(current + 1) : null,
        ),
      ],
    );
  }
}
