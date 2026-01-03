import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class DiscoverySection extends HookWidget {
  final int refreshTrigger;
  final String category;
  final VoidCallback? onSeeAll;

  const DiscoverySection({
    super.key,
    required this.refreshTrigger,
    required this.category,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final repository = useFicRepository();
    final user = useCurrentUser();
    final errorReporter = useErrorReporter();

    final category = this.category;

    final recentlyFinishedFicsFuture = useFuture(
      useMemoized(() => repository.getRecentlyFinishedFics(user!.id, 5), [refreshTrigger]),
    );

    final latestFicsFuture = useFuture(
      useMemoized(() => repository.getLatestUnreadFics(user!.id, 5), [refreshTrigger]),
    );

    final bool isLoading =
        (recentlyFinishedFicsFuture.isLoading && !recentlyFinishedFicsFuture.hasData) ||
        (latestFicsFuture.isLoading && !latestFicsFuture.hasData);

    final recentlyFinishedFics = recentlyFinishedFicsFuture.data ?? [];
    final latestFics = latestFicsFuture.data ?? [];

    if (recentlyFinishedFicsFuture.hasError) {
      errorReporter.handle(recentlyFinishedFicsFuture.error, recentlyFinishedFicsFuture.stackTrace);
    }

    if (latestFicsFuture.hasError) {
      errorReporter.handle(latestFicsFuture.error, latestFicsFuture.stackTrace);
    }

    final fics = switch (category) {
      "recentlyFinished" => recentlyFinishedFics,
      _ => latestFics,
    };

    final totalItems = isLoading ? 3 : fics.length + (onSeeAll != null && fics.isNotEmpty ? 1 : 0);

    BorderRadius getRadius(int index, int total) {
      if (total <= 1) return BorderRadius.circular(16);
      if (index == 0) {
        return const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(3),
          bottomRight: Radius.circular(3),
        );
      }
      if (index == total - 1) {
        return const BorderRadius.only(
          topLeft: Radius.circular(3),
          topRight: Radius.circular(3),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        );
      }
      return BorderRadius.circular(3);
    }

    if (isLoading) {
      return Column(
        children: [
          for (int i = 0; i < 3; i++) ...[
            Padding(
              padding: const .symmetric(horizontal: 8),
              child: Material(
                color: context.surfaceContainerLow,
                borderRadius: getRadius(i, 3),
                clipBehavior: .antiAlias,
                child: const ListTile(
                  dense: true,
                  title: CustomShimmer(height: 16, width: 120),
                  subtitle: CustomShimmer(height: 12, width: 80),
                ),
              ),
            ),
            if (i < 2) const SizedBox(height: 2),
          ],
        ],
      );
    }

    if (fics.isEmpty) {
      return Center(
        child: Padding(
          padding: const .all(24.0),
          child: Text(
            "No fics found in this category",
            style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
          ),
        ),
      );
    }

    BorderRadius getItemRadius(int index) => getRadius(index, totalItems);

    return Column(
      children: [
        for (int i = 0; i < fics.length; i++) ...[
          Padding(
            padding: const .symmetric(horizontal: 8),
            child: Material(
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
                  style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
                onTap: () => GoRouter.of(context).push('/fic/${fics[i].id}', extra: fics[i]),
              ),
            ),
          ),
          if (i < totalItems - 1) const SizedBox(height: 2),
        ],
        if (onSeeAll != null && fics.isNotEmpty)
          Padding(
            padding: const .symmetric(horizontal: 8),
            child: Material(
              color: context.surfaceContainerLow,
              borderRadius: getItemRadius(totalItems - 1),
              clipBehavior: .antiAlias,
              child: ListTile(
                dense: true,
                title: Text(
                  "View All",
                  style: context.bodySmall?.copyWith(
                    color: context.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: Icon(Icons.arrow_forward_rounded, size: 16, color: context.primary),
                onTap: onSeeAll,
              ),
            ),
          ),
      ],
    );
  }
}
