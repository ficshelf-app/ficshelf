import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';

class DiscoverySection extends HookWidget {
  final String category;
  final VoidCallback? onSeeAll;

  const DiscoverySection({super.key, required this.category, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();

    final recentlyFinishedSnapshot = useStream(
      useMemoized(() => db.getRecentlyFinished(5).watch()),
    );
    final latestSnapshot = useStream(useMemoized(() => db.getLatestUnread(5).watch()));

    if (recentlyFinishedSnapshot.hasError) {
      errorReporter.handle(
        recentlyFinishedSnapshot.error,
        recentlyFinishedSnapshot.stackTrace,
        context: context,
        message: 'Error loading recently finished fics',
      );
    }

    if (latestSnapshot.hasError) {
      errorReporter.handle(
        latestSnapshot.error,
        latestSnapshot.stackTrace,
        context: context,
        message: 'Error loading latest fics',
      );
    }

    final bool isLoading =
        (recentlyFinishedSnapshot.isLoading && !recentlyFinishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData);

    final recentlyFinished = recentlyFinishedSnapshot.data ?? [];
    final latest = latestSnapshot.data ?? [];

    final fics = switch (category) {
      "recentlyFinished" => recentlyFinished,
      _ => latest,
    };

    final totalItems = isLoading ? 3 : fics.length + (onSeeAll != null && fics.isNotEmpty ? 1 : 0);

    BorderRadius getRadius(int index, int total) {
      if (total <= 1) return .circular(16);
      if (index == 0) {
        return const .only(
          topLeft: .circular(16),
          topRight: .circular(16),
          bottomLeft: .circular(3),
          bottomRight: .circular(3),
        );
      }
      if (index == total - 1) {
        return const .only(
          topLeft: .circular(3),
          topRight: .circular(3),
          bottomLeft: .circular(16),
          bottomRight: .circular(16),
        );
      }
      return .circular(3);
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
                onTap: () => context.router.push(FicDetailsRoute(ficId: fics[i].id)),
              ),
            ),
          ),
          if (i < totalItems - 1) const SizedBox(height: 2),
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
                style: context.bodySmall?.copyWith(color: context.primary, fontWeight: .w600),
              ),
              trailing: Icon(Icons.arrow_forward_rounded, size: 16, color: context.primary),
              onTap: onSeeAll,
            ),
          ).paddingHorizontal(8),
      ],
    );
  }
}
