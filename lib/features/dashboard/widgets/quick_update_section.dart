import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/read_progress_control.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class QuickUpdateSection extends StatelessWidget {
  final Fic fic;
  final bool flat;

  const QuickUpdateSection({super.key, required this.fic, this.flat = false});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return M3ECard(
      variant: flat ? M3ECardVariant.elevated : M3ECardVariant.outlined,
      borderRadius: BorderRadius.circular(AppRadius.md),
      padding: EdgeInsets.zero,
      onPressed: () => context.router.navigate(DetailsRoute(ficId: fic.id)),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          FicCover(
            fic: fic,
            width: 80,
            height: 126,
            titleFontSize: AppTypeScale.caption,
            authorFontSize: AppTypeScale.tiny,
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: .start,
            children: [
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    fic.title,
                    style: typeScale.titleSmall.copyWith(
                      fontWeight: .bold,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  Text(
                    fic.author,
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ReadProgressControl(fic: fic, compact: true),
            ],
          ).expanded(),
        ],
      ).paddingAll(AppSpacing.md),
    ).paddingAll(AppSpacing.xs);
  }
}
