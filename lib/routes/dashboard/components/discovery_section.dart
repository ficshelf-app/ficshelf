import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/components/fields/single_select_button.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';

class DiscoverySection extends HookWidget {
  final String category;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback? onSeeAll;

  const DiscoverySection({
    super.key,
    required this.category,
    required this.onCategoryChanged,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();
    final semanticColors = context.semanticColors;

    final finishedSnapshot = useStream(useMemoized(() => db.queryRecentlyFinished(5).watch()));
    final latestSnapshot = useStream(useMemoized(() => db.queryLatestUnread(5).watch()));

    if (finishedSnapshot.hasError) {
      errorReporter.handle(
        finishedSnapshot.error,
        finishedSnapshot.stackTrace,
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
        (finishedSnapshot.isLoading && !finishedSnapshot.hasData) ||
        (latestSnapshot.isLoading && !latestSnapshot.hasData);

    final finished = finishedSnapshot.data ?? [];
    final latest = latestSnapshot.data ?? [];

    final fics = switch (category) {
      "finished" => finished,
      _ => latest,
    };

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

    Widget categorySwitcher() {
      return SingleSelectButton(
        label: "Discovery Category",
        selected: category,
        options: const {"latest": "Just Added", "finished": "Recently Finished"},
        onChanged: onCategoryChanged,
        showLabel: false,
      ).paddingHorizontal(AppSpacing.sm);
    }

    if (isLoading) {
      return Column(
        children: [
          categorySwitcher(),
          const SizedBox(height: AppSpacing.sm),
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
      return Column(
        children: [
          categorySwitcher(),
          Text(
            "No fics found in this category",
            style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
          ).paddingAll(AppSpacing.xl).toCenter(),
        ],
      );
    }

    BorderRadius getItemRadius(int index) => getRadius(index, totalItems);

    return Column(
      children: [
        categorySwitcher(),
        const SizedBox(height: AppSpacing.sm),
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
