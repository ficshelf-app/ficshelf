import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/library/widgets/library_item.dart';
import 'package:ficshelf/features/library/widgets/library_item_shimmer.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryPagedList extends StatelessWidget {
  const new({
    required this.pagingController,
    required this.shouldAnimateItems,
    required this.unseenUpdates,
    required this.isDefault,
    required this.onClearFilters,
    super.key,
  });
  final PagingController<int, Fic> pagingController;
  final ValueNotifier<bool> shouldAnimateItems;
  final Map<String, RefreshUpdate> unseenUpdates;
  final bool isDefault;
  final VoidCallback onClearFilters;

  static const _skeletonCount = 4;

  @override
  Widget build(BuildContext context) {
    Widget errorView(Object error, VoidCallback onRetry) => AppStateView.error(
      title: "Couldn't load your library",
      message: userMessage(error),
      onRetry: onRetry,
    );

    return PagingListener(
      controller: pagingController,
      builder: (context, state, fetchNextPage) {
        final itemCount = state.pages.fold(0, (count, page) => count + page.length);
        return PagedSliverList<int, Fic>(
          state: state,
          fetchNextPage: fetchNextPage,
          builderDelegate: PagedChildBuilderDelegate<Fic>(
            itemBuilder: (context, item, index) {
              final child = LibraryItem(
                fic: item,
                position: calculateCardPosition(index, itemCount),
                update: unseenUpdates[item.id],
              );

              if (index >= 10 || !shouldAnimateItems.value) return child;

              return child
                  .animate(key: ValueKey(item.id))
                  .fadeIn(duration: 400.ms, delay: (index % 10 * 50).ms)
                  .slideY(
                    begin: 0.1,
                    duration: 400.ms,
                    delay: (index % 10 * 50).ms,
                    curve: Curves.easeOut,
                  );
            },
            firstPageErrorIndicatorBuilder: (context, error) =>
                errorView(error, pagingController.refresh),
            newPageErrorIndicatorBuilder: (context, error) => errorView(error, fetchNextPage),
            noItemsFoundIndicatorBuilder: (context) => isDefault
                ? const AppStateView(
                    icon: M3EIcons.bookmark_add_outlined,
                    title: 'Your library awaits',
                    message: 'No fics in your list yet. Start by adding your favorite stories.',
                  )
                : AppStateView(
                    icon: M3EIcons.filter_alt_off,
                    title: 'No matching fics',
                    message: 'Try adjusting your filters or clearing them to see more stories.',
                    action: M3EButton.icon(
                      icon: const Icon(M3EIcons.clear),
                      label: const Text('Clear filters'),
                      onPressed: onClearFilters,
                    ),
                  ),
            noMoreItemsIndicatorBuilder: (context) =>
                SizedBox(height: AppChrome.shellScrollClearance(context)),
            firstPageProgressIndicatorBuilder: (context) => Column(
              children: [
                for (var i = 0; i < _skeletonCount; i++)
                  LibraryItemShimmer(position: calculateCardPosition(i, _skeletonCount)),
              ],
            ),
            newPageProgressIndicatorBuilder: (context) => const LibraryItemShimmer(position: .last),
          ),
        );
      },
    );
  }
}
