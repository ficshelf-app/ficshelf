import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_ui/material_ui.dart';

class DiscoveryList extends StatelessWidget {
  final List<Fic> fics;
  final bool isLoading;
  final VoidCallback? onSeeAll;

  const DiscoveryList({super.key, required this.fics, required this.isLoading, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;

    final totalItems = isLoading ? 3 : fics.length + (onSeeAll != null && fics.isNotEmpty ? 1 : 0);

    BorderRadius getRadius(int index, int total) {
      if (total <= 1) return .circular(AppRadius.lg);
      if (index == 0) {
        return const .only(
          topLeft: .circular(AppRadius.lg),
          topRight: .circular(AppRadius.lg),
          bottomLeft: .circular(AppRadius.cornerJoin),
          bottomRight: .circular(AppRadius.cornerJoin),
        );
      }
      if (index == total - 1) {
        return const .only(
          topLeft: .circular(AppRadius.cornerJoin),
          topRight: .circular(AppRadius.cornerJoin),
          bottomLeft: .circular(AppRadius.lg),
          bottomRight: .circular(AppRadius.lg),
        );
      }
      return .circular(AppRadius.cornerJoin);
    }

    if (isLoading) {
      return Column(
        children: [
          for (int i = 0; i < 3; i++) ...[
            Material(
              color: context.surfaceContainerLow,
              borderRadius: getRadius(i, 3),
              clipBehavior: .antiAlias,
              child: const ListTile(
                dense: true,
                title: CustomShimmer(height: 16, width: 120),
                subtitle: CustomShimmer(height: 12, width: 80),
              ),
            ).paddingHorizontal(AppSpacing.sm),
            if (i < 2) const SizedBox(height: AppSpacing.xxs),
          ],
        ],
      );
    }

    if (fics.isEmpty) {
      return Text(
        "No fics found in this category",
        style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
      ).paddingAll(AppSpacing.xl).toCenter();
    }

    BorderRadius getItemRadius(int index) => getRadius(index, totalItems);

    return Column(
      children: [
        for (int i = 0; i < fics.length; i++) ...[
          Material(
            color: context.surfaceContainerLow,
            borderRadius: getItemRadius(i),
            clipBehavior: .antiAlias,
            child: ListTile(
              dense: true,
              title: Text(
                fics[i].title,
                style: context.bodyMedium?.copyWith(fontWeight: .w600),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              subtitle: Text(
                fics[i].author,
                style: context.bodySmall?.copyWith(color: semanticColors.metadata.color),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              onTap: () => context.router.push(DetailsRoute(ficId: fics[i].id)),
            ),
          ).paddingHorizontal(AppSpacing.sm),
          if (i < totalItems - 1) const SizedBox(height: AppSpacing.xxs),
        ],
        if (onSeeAll != null && fics.isNotEmpty)
          Material(
            color: context.surfaceContainerLow,
            borderRadius: getItemRadius(totalItems - 1),
            clipBehavior: .antiAlias,
            child: ListTile(
              dense: true,
              title: Text(
                "View All",
                style: context.bodySmall?.copyWith(
                  color: semanticColors.metadata.color,
                  fontWeight: .w600,
                ),
              ),
              trailing: Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: semanticColors.metadata.color,
              ),
              onTap: onSeeAll,
            ),
          ).paddingHorizontal(AppSpacing.sm),
      ],
    );
  }
}
