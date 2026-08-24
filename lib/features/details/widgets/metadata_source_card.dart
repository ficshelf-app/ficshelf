import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class MetadataSourceCard extends StatelessWidget {
  final Fic fic;
  final Future<void> Function(String url) onOpenSource;

  const MetadataSourceCard({super.key, required this.fic, required this.onOpenSource});

  @override
  Widget build(BuildContext context) {
    final metadataTone = context.semanticColors.metadata;
    final isHttp = fic.source?.startsWith('http') == true;

    return Container(
          decoration: BoxDecoration(
            color: context.surface.alphaPercent(72),
            borderRadius: .circular(AppRadius.lg),
            border: Border.all(color: context.outline.alphaPercent(8)),
          ),
          clipBehavior: .antiAlias,
          child: Row(
            crossAxisAlignment: .center,
            children: [
              Container(
                padding: const .all(AppSpacing.xs + AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: metadataTone.container.alphaPercent(40),
                  borderRadius: .circular(AppRadius.round),
                ),
                child: Icon(Icons.link_rounded, size: 16, color: metadataTone.color),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    "Source",
                    style: context.labelMedium?.copyWith(
                      color: context.onSurfaceVariant,
                      fontWeight: .w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    fic.source ?? '',
                    overflow: .ellipsis,
                    maxLines: 2,
                    style: context.bodySmall?.copyWith(
                      color: isHttp ? metadataTone.color : context.onSurface,
                      decoration: isHttp ? TextDecoration.underline : null,
                    ),
                  ),
                ],
              ).expanded(),
            ],
          ).paddingAll(AppSpacing.md),
        )
        .onTap(() async {
          if (!isHttp) return;
          await onOpenSource(fic.source!);
        })
        .paddingOnly(top: AppSpacing.sm);
  }
}
