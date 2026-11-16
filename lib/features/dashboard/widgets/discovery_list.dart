import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/fic_list_item.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DiscoveryList extends StatelessWidget {
  const new({required this.fics, required this.isLoading, super.key, this.onSeeAll});
  final List<Fic> fics;
  final bool isLoading;
  final VoidCallback? onSeeAll;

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
        color: listColor,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        innerRadius: AppRadius.cornerJoin,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
        itemBuilder: (context, index) => Row(
          spacing: AppSpacing.md,
          children: [
            FicCover.placeholder(ficListCoverWidth),
            const Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.sm,
              children: [
                CustomShimmer(height: 16, width: 120),
                CustomShimmer(height: 12, width: 80),
              ],
            ),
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
        child: const AppStateView(
          icon: M3EIcons.inbox,
          title: 'Nothing here yet',
          message: 'No fics in this category yet.',
          compact: true,
        ),
      ).paddingHorizontal(AppSpacing.sm);
    }

    final rowCount = totalItems;
    return M3EList(
      itemCount: rowCount,
      color: listColor,
      innerRadius: AppRadius.cornerJoin,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      onTap: onSeeAll != null && fics.isNotEmpty
          ? (index) {
              if (index == fics.length) {
                onSeeAll!();
              } else {
                context.router.push(DetailsRoute(ficId: fics[index].id, initialFic: fics[index]));
              }
            }
          : (index) =>
                context.router.push(DetailsRoute(ficId: fics[index].id, initialFic: fics[index])),
      itemBuilder: (context, index) {
        if (index == fics.length) {
          return Row(
            children: [
              Text(
                'View All',
                style: typeScale.bodySmall.copyWith(color: scheme.primary, fontWeight: .w700),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(M3EIcons.arrow_forward_rounded, size: AppIconSize.sm, color: scheme.primary),
            ],
          );
        }

        return buildFicListItem(fics[index]);
      },
    );
  }
}
