import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/services.dart';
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

    Future<void> save(int value) async {
      try {
        await getIt<FicsDao>().updateReadChapter(fic.id, value);
        await HapticFeedback.lightImpact();
      } catch (e, st) {
        if (context.mounted) {
          getIt<ErrorReporter>().handle(
            e,
            st,
            context: context,
            message: "Error updating read chapter",
          );
        }
      }
    }

    void step(int delta) {
      final next = (chapter.value + delta).clamp(1, total);
      if (next == chapter.value) return;
      chapter.value = next;
      save(next);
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
          M3ESlider.wavy(
            value: chapter.value.toDouble(),
            min: 1,
            max: total.toDouble(),
            label: '${chapter.value}',
            semanticLabel: 'Chapter read',
            onChanged: (v) => chapter.value = v.round(),
            onChangeEnd: (v) => save(v.round()),
          ),
        Row(
          spacing: AppSpacing.xs,
          children: [
            M3EIconButton(
              icon: const Icon(M3EIcons.remove_rounded),
              tooltip: 'Previous chapter',
              variant: .tonal,
              onPressed: chapter.value > 1 ? () => step(-1) : null,
            ),
            M3EIconButton(
              icon: const Icon(M3EIcons.add_rounded),
              tooltip: 'Next chapter',
              variant: .tonal,
              onPressed: chapter.value < total ? () => step(1) : null,
            ),
            const Spacer(),
            ?trailing,
          ],
        ),
      ],
    );
  }
}
