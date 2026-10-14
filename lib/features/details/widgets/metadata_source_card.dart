import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MetadataSourceCard extends StatelessWidget {
  final Fic fic;
  final Future<void> Function(String url) onOpenSource;

  const MetadataSourceCard({super.key, required this.fic, required this.onOpenSource});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final isHttp = fic.source?.startsWith('http') == true;

    return M3ECard(
      variant: .outlined,
      borderRadius: BorderRadius.circular(M3EShapes.full),
      border: BorderSide(color: scheme.outlineVariant),
      onPressed: isHttp
          ? () {
              onOpenSource(fic.source!);
            }
          : null,
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Container(
            padding: const .all(AppSpacing.xs + AppSpacing.xxs),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer.alphaPercent(40),
              borderRadius: BorderRadius.circular(M3EShapes.full),
            ),
            child: Icon(M3EIcons.link_rounded, size: 16, color: scheme.tertiary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                "Source",
                style: theme.typeScale.labelMedium.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: .w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                fic.source ?? '',
                overflow: .ellipsis,
                maxLines: 2,
                style: theme.typeScale.bodySmall.copyWith(
                  color: isHttp ? scheme.tertiary : scheme.onSurface,
                  decoration: isHttp ? TextDecoration.underline : null,
                ),
              ),
            ],
          ).expanded(),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs + 1),
    ).paddingOnly(top: AppSpacing.xs, left: AppSpacing.sm, right: AppSpacing.sm);
  }
}
