import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/chapter_step_buttons.dart';
import 'package:ficshelf/core/widgets/domain/save_read_chapter.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsChapterProgress extends HookWidget {
  final Fic fic;
  final Color foreground;
  final Widget? trailing;

  const DetailsChapterProgress({
    super.key,
    required this.fic,
    required this.foreground,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final typeScale = M3ETheme.of(context).typeScale;
    final total = fic.chapters ?? 1;
    final persisted = (fic.readChapter ?? 1).clamp(1, total);
    final chapter = useState(persisted);
    useEffect(() {
      chapter.value = persisted;
      return null;
    }, [persisted]);

    void update(int value) {
      chapter.value = value;
      saveReadChapter(context, fic, value);
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          spacing: AppSpacing.sm,
          children: [
            Text(
              '${chapter.value}',
              style: typeScale.displayMedium.copyWith(
                fontWeight: .w800,
                height: 1,
                color: foreground,
              ),
            ),
            Text('of $total chapters', style: typeScale.titleMedium.copyWith(color: foreground)),
            const Spacer(),
            Text(
              '${(chapter.value / total * 100).round()}%',
              style: typeScale.titleLarge.copyWith(fontWeight: .w700, color: foreground),
            ),
          ],
        ),
        if (total > 1)
          M3ESlider(
            value: chapter.value.toDouble(),
            min: 1,
            max: total.toDouble(),
            label: '${chapter.value}',
            semanticLabel: 'Chapter read',
            onChanged: (v) => chapter.value = v.round(),
            onChangeEnd: (v) => update(v.round()),
          ),
        Row(
          children: [
            ChapterStepButtons(current: chapter.value, max: total, onChanged: update),
            const Spacer(),
            ?trailing,
          ],
        ),
      ],
    );
  }
}
