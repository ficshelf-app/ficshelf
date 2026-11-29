import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/features/library/widgets/library_indicators.dart';
import 'package:ficshelf/features/library/widgets/library_item.dart';
import 'package:ficshelf/features/library/widgets/library_item_shimmer.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryPagedList extends HookWidget {
  const new({
    required this.pagingController,
    required this.shouldAnimateItems,
    required this.isDefault,
    required this.onClearFilters,
    super.key,
  });
  final PagingController<int, Fic> pagingController;
  final ValueNotifier<bool> shouldAnimateItems;
  final bool isDefault;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final unseenUpdates =
        useStream(useMemoized(getIt<RefreshDao>().watchUnseenUpdates)).data ?? const {};

    return PagingListener(
      controller: pagingController,
      builder: (context, state, fetchNextPage) => PagedSliverList<int, Fic>(
        state: state,
        fetchNextPage: fetchNextPage,
        builderDelegate: PagedChildBuilderDelegate<Fic>(
          itemBuilder: (context, item, index) {
            final child = LibraryItem(
              fic: item,
              position: calculateCardPosition(index, pagingController.items!.length),
              update: unseenUpdates[item.id],
            );

            // Only animate if enabled (initial load) and within the first few items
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
          firstPageErrorIndicatorBuilder: (context) => LibraryErrorIndicator(
            error: userMessage(pagingController.error),
            onRetry: pagingController.refresh,
          ),
          newPageErrorIndicatorBuilder: (context) => LibraryErrorIndicator(
            error: userMessage(pagingController.error),
            onRetry: fetchNextPage,
          ),
          noItemsFoundIndicatorBuilder: (context) {
            if (!isDefault) {
              return LibraryNoResultsIndicator(onClearFilters: onClearFilters);
            }
            return const LibraryEmptyIndicator();
          },
          noMoreItemsIndicatorBuilder: (context) =>
              SizedBox(height: AppChrome.shellScrollClearance(context)),
          firstPageProgressIndicatorBuilder: (context) => nil,
          newPageProgressIndicatorBuilder: (context) => const LibraryItemShimmer(position: .last),
        ),
      ),
    );
  }
}
