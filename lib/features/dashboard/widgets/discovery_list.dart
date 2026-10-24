import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DiscoveryList extends StatelessWidget {
  final List<Fic> fics;
  final bool isLoading;
  final VoidCallback? onSeeAll;

  const DiscoveryList({super.key, required this.fics, required this.isLoading, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final totalItems = isLoading ? 3 : fics.length + (onSeeAll != null && fics.isNotEmpty ? 1 : 0);
    final listColor = scheme.surfaceContainerLow;

    if (isLoading) {
      return M3EList(
        itemCount: 3,
        gap: AppSpacing.xxs,
        color: listColor,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemBuilder: (context, index) => const Column(
          crossAxisAlignment: .start,
          children: [
            CustomShimmer(height: 16, width: 120),
            SizedBox(height: 8),
            CustomShimmer(height: 12, width: 80),
          ],
        ),
      );
    }

    if (fics.isEmpty) {
      return M3ECard(
        variant: .filled,
        color: listColor,
        borderRadius: .circular(AppRadius.lg),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
        child: Center(
          child: Column(
            mainAxisSize: .min,
            children: [
              Icon(M3EIcons.inbox, size: 32, color: scheme.onSurfaceVariant.alphaPercent(50)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No fics in this category yet',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ).paddingHorizontal(AppSpacing.sm);
    }

    final rowCount = totalItems;
    return M3EList(
      itemCount: rowCount,
      gap: AppSpacing.xxs,
      color: listColor,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      onTap: onSeeAll != null && fics.isNotEmpty
          ? (index) {
              if (index == fics.length) {
                onSeeAll!();
              } else {
                context.router.push(DetailsRoute(ficId: fics[index].id));
              }
            }
          : (index) => context.router.push(DetailsRoute(ficId: fics[index].id)),
      itemBuilder: (context, index) {
        if (index == fics.length) {
          return Row(
            children: [
              Text(
                'View All',
                style: typeScale.bodySmall.copyWith(color: scheme.primary, fontWeight: .w600),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(M3EIcons.arrow_forward_rounded, size: 16, color: scheme.primary),
            ],
          );
        }

        final fic = fics[index];
        return Row(
          spacing: AppSpacing.md,
          children: [
            ClipRRect(
              borderRadius: .circular(AppRadius.sm),
              child: FicCover(fic: fic, width: 44, height: 66),
            ),
            Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  fic.title,
                  style: typeScale.bodyMedium.copyWith(fontWeight: .w600, color: scheme.onSurface),
                  maxLines: 2,
                  overflow: .ellipsis,
                ),
                Text(
                  fic.author,
                  style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ],
            ).expanded(),
          ],
        );
      },
    );
  }
}
