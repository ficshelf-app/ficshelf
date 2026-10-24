import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/change_read_status.dart';
import 'package:ficshelf/core/widgets/domain/chapter_step_buttons.dart';
import 'package:ficshelf/core/widgets/domain/save_read_chapter.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class QuickUpdateSection extends StatelessWidget {
  final Fic fic;

  const QuickUpdateSection({super.key, required this.fic});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final total = fic.chapters ?? 1;
    final chapter = (fic.readChapter ?? 1).clamp(1, total);

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: EdgeInsets.zero,
      onPressed: () => context.router.navigate(DetailsRoute(ficId: fic.id)),
      child: Row(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.md,
        children: [
          Align(child: FicCover(fic: fic, width: 80, height: 126)),
          Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(
                fic.title,
                style: typeScale.titleSmall.copyWith(fontWeight: .bold, color: scheme.onSurface),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              Text(
                fic.author,
                style: typeScale.bodySmall.copyWith(color: scheme.onSurface.alphaPercent(75)),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: .baseline,
                textBaseline: .alphabetic,
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    '$chapter',
                    style: typeScale.headlineSmall.copyWith(
                      fontWeight: .w800,
                      height: 1,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    'of $total',
                    style: typeScale.bodyMedium.copyWith(color: scheme.onSurface.alphaPercent(75)),
                  ),
                  const Spacer(),
                  Text(
                    '${(chapter / total * 100).round()}%',
                    style: typeScale.titleSmall.copyWith(
                      fontWeight: .w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              M3EProgressIndicator.linear(
                value: chapter / total,
                color: scheme.primary,
                trackColor: scheme.primary.alphaPercent(24),
              ).paddingOnly(top: AppSpacing.xs, bottom: AppSpacing.md),
              Row(
                spacing: AppSpacing.xs,
                children: [
                  ChapterStepButtons(
                    current: chapter,
                    max: total,
                    onChanged: (value) => saveReadChapter(context, fic, value),
                  ),
                  const Spacer(),
                  M3EButton.icon(
                    onPressed: () => changeReadStatus(context, fic, ReadStatus.finished),
                    icon: const Icon(M3EIcons.check_rounded),
                    label: const Text('Finish'),
                    size: M3EButtonSize.sm,
                    decoration: M3EButtonDecoration(
                      backgroundColor: WidgetStateProperty.all(scheme.primary),
                      foregroundColor: WidgetStateProperty.all(scheme.onPrimary),
                    ),
                  ),
                  M3EMenu.entries(
                    position: .bottomEnd,
                    anchorBuilder: (context, open) => M3EIconButton(
                      icon: const Icon(M3EIcons.more_vert),
                      tooltip: 'More actions',
                      variant: .standard,
                      onPressed: open,
                    ),
                    entries: [
                      const M3EMenuEntry(
                        label: 'Mark as abandoned',
                        trailing: Icon(Icons.block_rounded),
                        value: ReadStatus.abandoned,
                      ),
                    ],
                    onSelected: (status) => changeReadStatus(context, fic, status as ReadStatus),
                  ),
                ],
              ),
            ],
          ).expanded(),
        ],
      ).paddingAll(AppSpacing.md),
    ).paddingAll(AppSpacing.xs);
  }
}
