import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/domain/reading_actions.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/navigation/cover_flight.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/chapter_count.dart';
import 'package:ficshelf/core/widgets/domain/chapter_step_buttons.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class QuickUpdateSection extends HookWidget {
  const new({required this.fic, super.key});
  final Fic fic;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final coverKey = useMemoized(GlobalKey.new);
    final total = fic.chapters ?? 1;
    final chapter = (fic.readChapter ?? 1).clamp(1, total);

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: EdgeInsets.zero,
      onPressed: () => pushDetailsWithCover(context, fic: fic, coverKey: coverKey, navigate: true),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 158),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            KeyedSubtree(
              key: coverKey,
              child: FicCover(fic: fic),
            ),
            Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Text(
                  fic.title,
                  style: theme.typography.emphasized.titleSmall.copyWith(color: scheme.onSurface),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
                Text(
                  fic.author,
                  style: typeScale.bodySmall.copyWith(color: scheme.onSurface.alphaPercent(75)),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                ChapterCount(
                  current: chapter,
                  total: total,
                  color: scheme.onSurface,
                  compact: true,
                ),
                M3EProgressIndicator.linear(
                  value: chapter / total,
                  color: scheme.primary,
                  trackColor: scheme.primary.alphaPercent(24),
                ).paddingOnly(top: AppSpacing.xs, bottom: AppSpacing.sm),
                Wrap(
                  alignment: .spaceBetween,
                  crossAxisAlignment: .center,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ChapterStepButtons(
                      current: chapter,
                      max: total,
                      onChanged: (value) => saveReadChapter(context, fic, value),
                    ),
                    M3ESplitButton<ReadStatus>(
                      items: null,
                      label: 'Finish',
                      leadingIcon: M3EIcons.check_rounded,
                      trailingTooltip: 'More actions',
                      onPressed: () => changeReadStatus(context, fic, ReadStatus.finished),
                      m3eMenuBuilder: (_) => const [
                        M3EMenuEntry(
                          label: 'Mark as abandoned',
                          trailing: Icon(M3EIcons.block_rounded),
                          value: ReadStatus.abandoned,
                        ),
                      ],
                      onSelected: (status) => changeReadStatus(context, fic, status),
                    ),
                  ],
                ),
              ],
            ).expanded(),
          ],
        ).paddingAll(AppSpacing.md),
      ),
    ).paddingAll(AppSpacing.xs);
  }
}
